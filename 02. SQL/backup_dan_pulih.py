# ==============================================================================
# GeoMedis Surabaya - Backup (.dump) & Uji Pulih PostGIS
# Tidak menimpa backup.dump lama: hasil disimpan sebagai backup_YYYYMMDD_HHMM.dump
# Pakai:  python "02. SQL/backup_dan_pulih.py"                 (buat backup)
#         python "02. SQL/backup_dan_pulih.py" --uji-pulih     (pulihkan ke DB sementara lalu hapus)
# ==============================================================================

import argparse
import os
import shutil
import subprocess
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
PG_BIN = Path(r"C:\Program Files\PostgreSQL\18\bin")


def _load_env() -> None:
    f = ROOT / ".env"
    if f.exists():
        for line in f.read_text(encoding="utf-8").splitlines():
            if "=" in line and not line.strip().startswith("#"):
                k, v = line.split("=", 1)
                os.environ.setdefault(k.strip(), v.strip().strip('"'))


def _tool(name: str) -> str:
    p = PG_BIN / f"{name}.exe"
    return str(p) if p.exists() else (shutil.which(name) or name)


def _conn() -> list[str]:
    return ["-h", os.getenv("PGHOST", "localhost"), "-p", os.getenv("PGPORT", "5432"), "-U", os.getenv("PGUSER", "postgres")]


def buat_backup() -> Path:
    db = os.getenv("PGDATABASE", "geomedis_surabaya")
    out = HERE / f"backup_{datetime.now():%Y%m%d_%H%M}.dump"
    cmd = [_tool("pg_dump"), *_conn(), "-Fc", "--no-owner", "--no-privileges", "-f", str(out), db]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit(f"pg_dump gagal: {r.stderr.strip()}")
    print(f"[OK] Backup dibuat: {out} ({out.stat().st_size:,} byte)")
    return out


def uji_pulih(dump: Path) -> None:
    tmp = "geomedis_uji_pulih_tmp"
    psql = [_tool("psql"), *_conn(), "-d", "postgres", "-v", "ON_ERROR_STOP=1"]
    subprocess.run([*psql, "-c", f'DROP DATABASE IF EXISTS "{tmp}"'], check=True, capture_output=True)
    subprocess.run([*psql, "-c", f'CREATE DATABASE "{tmp}"'], check=True, capture_output=True)
    try:
        subprocess.run([_tool("psql"), *_conn(), "-d", tmp, "-c", "CREATE EXTENSION IF NOT EXISTS postgis"],
                       check=True, capture_output=True)
        r = subprocess.run([_tool("pg_restore"), *_conn(), "--no-owner", "--no-privileges", "-d", tmp, str(dump)],
                           capture_output=True, text=True)
        print(f"pg_restore --no-owner selesai (kode {r.returncode}). Catatan: {r.stderr.strip()[:300] or 'tanpa pesan'}")
        q = subprocess.run([_tool("psql"), *_conn(), "-d", tmp, "-At", "-c",
                            "SELECT (SELECT count(*) FROM rumah_sakit)||' RS, '||(SELECT count(*) FROM wilayah_kecamatan)||' kecamatan, '"
                            "||(SELECT count(*) FROM jaringan_jalan)||' ruas jalan'"], capture_output=True, text=True)
        print(f"[HASIL UJI PULIH] {q.stdout.strip() or q.stderr.strip()}")
    finally:
        subprocess.run([*psql, "-c", f'DROP DATABASE IF EXISTS "{tmp}"'], capture_output=True)
        print(f"[OK] Database sementara '{tmp}' dihapus.")


def main() -> None:
    _load_env()
    ap = argparse.ArgumentParser()
    ap.add_argument("--uji-pulih", action="store_true", help="Uji pulih backup terbaru ke DB sementara")
    ap.add_argument("--dump", help="File .dump yang diuji (default: backup terbaru)")
    a = ap.parse_args()
    dump = Path(a.dump) if a.dump else buat_backup()
    if a.uji_pulih:
        uji_pulih(dump)


if __name__ == "__main__":
    main()
