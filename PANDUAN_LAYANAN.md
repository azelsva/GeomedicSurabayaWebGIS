# Panduan Layanan GeoServer (WMS/WFS), QGIS & API WebGIS

Dokumen ini menjelaskan cara menjalankan dan menggunakan layanan spasial pada **GeoMedis Surabaya**, baik layanan OGC (**WMS/WFS** via GeoServer untuk QGIS) maupun endpoint **WebGIS & API** (`Shiny for Python`).

---

## 1. Arsitektur Layanan

Database **PostgreSQL/PostGIS (`geomedis_surabaya`, `EPSG:32749`)** menjadi sumber data utama (dengan *fallback* otomatis ke folder `01. DATA/` jika PostGIS tidak aktif). Konfigurasi koneksi dapat diatur melalui `.env` (`PGHOST`, `PGPORT`, `PGUSER`, `PGPASSWORD`, `PGDATABASE`, dan opsional `GEOSERVER_BASE_URL`):
- **WebGIS (`03. SCRIPT/01_Program.py`):** Membaca PostGIS (atau *fallback* `01. DATA/`) untuk peta interaktif, routing, dashboard, ekspor PDF/CSV/GeoJSON, serta menyediakan **endpoint OGC WMS/WFS/OWS bawaan** agar layanan tetap berjalan 24/7 (termasuk di Posit/cloud tanpa GeoServer terpisah).
- **GeoServer Lokal (Port `8080`, Opsional):** Membaca PostGIS yang sama untuk mempublikasikan layanan standar OGC (**WMS** & **WFS**) ke **QGIS Desktop** di lingkungan lokal.

---

## 2. Menjalankan GeoServer (Windows + JDK 25)

Pada GeoServer `3.0.x-bin` dengan **Java JDK 25**, jalankan GeoServer tanpa *Marlin patch* agar rendering `GetMap` berjalan normal:

```powershell
cd "D:\SOFTWARE\geoserver-3.0.x-latest-bin"
$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-25.0.5.10002-hotspot"
& "$env:JAVA_HOME\bin\java.exe" "--add-exports=java.desktop/sun.awt.image=ALL-UNNAMED" "--add-opens=java.base/java.lang=ALL-UNNAMED" "--add-opens=java.base/java.util=ALL-UNNAMED" "--add-opens=java.base/java.lang.reflect=ALL-UNNAMED" "--add-opens=java.base/java.text=ALL-UNNAMED" "--add-opens=java.desktop/java.awt.font=ALL-UNNAMED" "--add-opens=java.desktop/sun.awt.image=ALL-UNNAMED" "--add-opens=java.naming/com.sun.jndi.ldap=ALL-UNNAMED" "--add-opens=java.desktop/sun.java2d.pipe=ALL-UNNAMED" "-DGEOSERVER_DATA_DIR=D:\SOFTWARE\geoserver-3.0.x-latest-bin\data_dir" "-Djava.awt.headless=true" "-DSTOP.PORT=8079" "-DSTOP.KEY=geoserver" -jar start.jar
```

Tunggu hingga muncul log `Started`, lalu buka **`http://localhost:8080/geoserver`** (login default: `admin` / `geoserver`).

> **Catatan:** Setelah restart laptop, terminal GeoServer harus dijalankan ulang, namun seluruh konfigurasi workspace, store, dan layer tetap tersimpan aman di `data_dir`.

---

## 3. Publikasi Layer PostGIS di GeoServer

1. **Workspace:** Buat workspace bernama **`Geomedis`**.
2. **Store:** Buat store **PostGIS** bernama **`geomedis_postgis`** (`host: localhost`, `port: 5432`, `database: geomedis_surabaya`, `schema: public`, `user: postgres`).
3. **Publish 5 Layer Spasial:**
   - `rumah_sakit`
   - `wilayah_kecamatan`
   - `jaringan_jalan`
   - `titik_bottleneck`
   - `rel_ka` *(Jalur Rel Kereta Api Surabaya — RBI 25K BIG, 120 fitur)*
4. Pada tab **Data** tiap layer:
   - **Declared SRS:** `EPSG:32749`
   - **Native Bounding Box (`EPSG:32749`):** `Min X: 675516.31`, `Min Y: 9187084.8`, `Max X: 703935.36`, `Max Y: 9204792.37` *(gunakan manual jika `Compute from data` mengembalikan `1/-1` sebelum `ANALYZE`)*.
   - **Lat/Lon Bounding Box (`EPSG:4326`):** Klik **`Compute from native bounds`** (`112.590108, -7.351475, 112.846834, -7.190392`).
5. **Preview Peta:** Buka menu **`GeoServer` → `Browse Layers`** → klik **`OpenLayers`** pada layer yang ingin dicek.

---

## 4. Endpoint WMS & WFS (Untuk QGIS)

Tersedia dua opsi URL dasar untuk **QGIS Desktop**:

### Opsi A — Endpoint Bawaan WebGIS (24/7, Tanpa GeoServer Terpisah)
Gunakan URL host WebGIS yang sedang berjalan (lokal `http://127.0.0.1:8000` atau domain deploy seperti Posit):
- **Layanan WMS (`1.3.0`):** `http://127.0.0.1:8000/geoserver/Geomedis/wms`
- **Layanan WFS (`1.1.0`):** `http://127.0.0.1:8000/geoserver/Geomedis/wfs`
- **Layanan OWS (Auto-dispatch WMS/WFS berdasarkan parameter `SERVICE`):** `http://127.0.0.1:8000/geoserver/Geomedis/ows`

### Opsi B — GeoServer Lokal (`localhost:8080`)
- **Layanan WMS (Add WMS/WMTS Layer):**
  ```text
  http://localhost:8080/geoserver/Geomedis/wms
  ```
- **Layanan WFS (Add WFS / OGC API - Features Layer):**
  ```text
  http://localhost:8080/geoserver/Geomedis/wfs
  ```

### Langkah di QGIS:
1. Buka **Layer → Add Layer → Add WMS/WMTS Layer** (atau **Add WFS / OGC API - Features Layer**).
2. Klik **New**, isi **Name** (`GeoMedis WMS` / `GeoMedis WFS`) dan **URL** di atas (Opsi A atau B), lalu klik **OK**.
3. Klik **Connect**, pilih layer (`rumah_sakit`, `wilayah_kecamatan`, `jaringan_jalan`, `titik_bottleneck`, `rel_ka`), lalu klik **Add**.

### URL Uji Langsung di Browser (contoh lokal WebGIS `127.0.0.1:8000`, atau ganti dengan `localhost:8080` untuk GeoServer):
- **WMS GetCapabilities:** `http://127.0.0.1:8000/geoserver/Geomedis/wms?service=WMS&version=1.3.0&request=GetCapabilities`
- **WFS GetCapabilities:** `http://127.0.0.1:8000/geoserver/Geomedis/wfs?service=WFS&version=1.1.0&request=GetCapabilities`
- **WFS GeoJSON Rumah Sakit:** `http://127.0.0.1:8000/geoserver/Geomedis/ows?service=WFS&version=1.0.0&request=GetFeature&typeName=Geomedis:rumah_sakit&outputFormat=application/json`

---

## 5. Daftar Halaman & API WebGIS (`http://127.0.0.1:8000`)

### Halaman Antarmuka
| Path | Fungsi |
|---|---|
| `/peta` | Peta interaktif, kontrol layer, rute layanan kesehatan OSRM & unduh peta PDF sesuai tampilan |
| `/dashboard` | Statistik ketimpangan akses RS per kecamatan (`fn_disparity_kecamatan`) |
| `/katalog` | Tabel 68 RS Kemenkes RI & unduh CSV |
| `/wms-wfs` | Halaman ringkasan endpoint WMS/WFS (dengan tombol *Copy*) & sampel GeoJSON |
| `/tentang` | Profil proyek, SDGs, kontributor, metadata dataset (unduh GeoJSON), & 3 query PostGIS |

### Endpoint API (`/api/...`)
| Endpoint | Keterangan |
|---|---|
| `GET /api/health` | Status koneksi PostGIS dan jumlah fitur |
| `GET /api/route?lat=...&lon=...&detour=false&target_kode=...` | Rute ke RS terdekat/pilihan + eksekusi query radius RS 5 km & bottleneck 3 km |
| `GET /api/analisis/disparity` | Hasil query `fn_disparity_kecamatan()` |
| `GET /api/analisis/radius-rs?lat=...&lon=...&radius_m=5000` | Hasil query `fn_rs_dalam_radius()` |
| `GET /api/analisis/bottleneck-sekitar?lat=...&lon=...&radius_m=3000` | Hasil query `fn_bottleneck_sekitar_titik()` |
| `GET /api/export/csv` | Unduh tabel *spatial disparity* kecamatan (CSV) |
| `GET /api/export/rs-csv` | Unduh katalog 68 Rumah Sakit Kemenkes (CSV) |
| `GET /api/export/dataset/{layer}` | Unduh dataset `rumah_sakit`, `titik_bottleneck`, `wilayah_kecamatan`, `jaringan_jalan`, atau `rel_ka` (GeoJSON) |
| `GET /api/export/geojson` | Unduh GeoJSON 68 Rumah Sakit Surabaya |
| `GET /api/export/pdf` | Unduh layout peta kartografi A3 (PDF) |
| `GET/POST /geoserver/Geomedis/wms` | Endpoint OGC WMS 1.3.0 bawaan (`GetCapabilities`, `GetMap` PNG) |
| `GET/POST /geoserver/Geomedis/wfs` | Endpoint OGC WFS 1.1.0 bawaan (`GetCapabilities`, `DescribeFeatureType`, `GetFeature` GML/GeoJSON) |
| `GET/POST /geoserver/Geomedis/ows` | Endpoint OGC OWS auto-dispatch WMS/WFS berdasarkan parameter `SERVICE` |
