<h1 align="center">GeoMedis Surabaya</h1>

<p align="center">
  Aplikasi WebGIS Aksesibilitas Rumah Sakit & Zonasi Risiko berbasis
  <strong>Shiny for Python</strong>, <strong>Leaflet.js</strong>,
  <strong>PostgreSQL/PostGIS</strong>, dan <strong>OGC WMS/WFS</strong>
  untuk memetakan rute layanan kesehatan, titik <em>bottleneck</em> perlintasan rel kereta api,
  jaringan jalan riil, serta ketimpangan fasilitas kesehatan antar-kecamatan di Kota Surabaya.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Python-3.10%2B-3776AB?logo=python&logoColor=white" alt="Python 3.10+">
  <img src="https://img.shields.io/badge/Shiny-for%20Python-007BC2" alt="Shiny for Python">
  <img src="https://img.shields.io/badge/PostgreSQL-PostGIS%20(EPSG%3A32749)-336791?logo=postgresql&logoColor=white" alt="PostGIS">
  <img src="https://img.shields.io/badge/Leaflet-Interaktif-199900?logo=leaflet&logoColor=white" alt="Leaflet">
  <img src="https://img.shields.io/badge/OGC-WMS%20%7C%20WFS-orange" alt="OGC WMS/WFS">
  <img src="https://img.shields.io/badge/License-MIT-yellow" alt="MIT License">
</p>

<p align="center">
  🌐 <strong>Buka WebGIS (Posit) :</strong> <code>&lt;ISI_LINK_POSIT_DI_SINI&gt;</code><br>
  📘 <a href="./PANDUAN_LAYANAN.md">Panduan Layanan WMS/WFS & API</a> &nbsp;•&nbsp;
  🗂️ <a href="https://github.com/azelsva/GeomedicSurabayaWebGIS">Repositori Data & Script</a>
</p>

---

## 01. Dataset Spasial (`01. DATA/`)

Seluruh dataset menggunakan sistem referensi koordinat geografis (`EPSG:4326`) pada berkas statik dan disimpan dalam proyeksi UTM Zona 49S (`EPSG:32749`) di PostgreSQL/PostGIS.

| **No.** | **Berkas** | **Tipe** | **Keterangan** |
|---:|---|---|---|
| 1 | `rumah_sakit.geojson` | Point | Sebaran 68 Rumah Sakit rujukan Kemenkes RI di Kota Surabaya |
| 2 | `wilayah_kecamatan.geojson` | MultiPolygon | Batas administrasi 31 kecamatan di Kota Surabaya |
| 3 | `jaringan_jalan_utama.geojson` | MultiLineString | Jaringan jalan utama Kota Surabaya |
| 4 | `jaringan_jalan_bernama.geojson` | MultiLineString | Jaringan jalan bernama untuk pencarian & pelabelan |
| 5 | `rel_ka.geojson` | MultiLineString | Jalur rel kereta api Kota Surabaya (BIG RBI 1:25.000, 120 fitur) |
| 6 | `bottleneck_rel_ka.json` | Point / JSON | Titik *bottleneck* perlintasan rel kereta api sebidang |
| 7 | `road_graph.json` | JSON | Graf jaringan jalan untuk perhitungan rute alternatif |
| 8 | `metadata.csv` & `sumber_data.csv` | CSV | Metadata dataset dan daftar sumber data |

---

## 02. Struktur Direktori

```text
SHINY FOR PHYTON_V2/
├── 01. DATA/                    # Dataset GeoJSON/JSON, CSV & logo (ITS, Geomatika)
├── 02. SQL/                     # Skrip PostGIS, ERD pgAdmin & backup database
│   ├── 01_aktivasi_postgis.sql  # Aktivasi ekstensi PostGIS
│   ├── 02_tabel_dan_indeks.sql  # Skema tabel (EPSG:32749) & indeks GiST
│   ├── 03_contoh_query.sql      # Contoh query analisis spasial
│   ├── 04_views_functions.sql   # 3 fungsi analisis spasial PostGIS
│   ├── ERD BY PGADMIN.pgerd     # Diagram ERD pgAdmin
│   ├── ERD BY PGADMIN.sql       # Skrip DDL dari ERD pgAdmin
│   └── backup.dump              # Backup database (custom format pg_dump PostgreSQL 15)
├── 03. SCRIPT/                  # Kode utama aplikasi WebGIS
│   ├── 01_Program.py            # Backend Shiny, PostGIS, OSRM, ekspor PDF & OGC WMS/WFS
│   └── 02_UI.py                 # Antarmuka Shiny UI/CSS/JS (Leaflet.js)
├── app.py                       # Entrypoint default untuk `shiny run`
├── main.py                      # Entrypoint ASGI untuk deploy (uvicorn / Vercel)
├── .env                         # Konfigurasi variabel lingkungan (lokal, tidak di-commit)
├── requirements.txt             # Daftar pustaka Python
├── PANDUAN_LAYANAN.md           # Panduan layanan WMS/WFS, QGIS & daftar endpoint API
└── README.md                    # Dokumentasi proyek
```

---

## 03. Fitur Utama & Analisis PostGIS

| **Halaman** | **Path** | **Fitur Utama** |
|---|---|---|
| **Peta Interaktif** | `/peta` | Pencarian rute RS terdekat berbasis jaringan jalan **OSRM**, penalti perlintasan rel sebidang (*bottleneck*), deteksi jam sibuk & cuaca, kontrol layer (5 layer + 4 basemap), serta ekspor **Peta Kartografi A3 (PDF)** |
| **Dashboard** | `/dashboard` | Statistik zonasi ketimpangan (*spatial disparity*) akses RS per kecamatan (`fn_disparity_kecamatan`) + ekspor CSV & PDF |
| **Katalog RS** | `/katalog` | Tabel 68 Rumah Sakit Kemenkes RI di Surabaya + ekspor CSV |
| **Layanan WMS/WFS** | `/wms-wfs` | Endpoint **OGC WMS 1.3.0 / WFS 1.1.0 / OWS** bawaan yang berjalan 24/7 (dengan tombol *Copy* & sampel GeoJSON) |
| **Tentang & Metadata** | `/tentang` | Profil proyek, SDGs, kontributor, metadata dataset (unduh GeoJSON per layer), dan ringkasan query PostGIS |

### 3 Fungsi Analisis Spasial PostGIS (`02. SQL/04_views_functions.sql`)
1. `fn_disparity_kecamatan()` — Menghitung ketimpangan aksesibilitas layanan kesehatan per kecamatan (`ST_Area`, `ST_Intersects`).
2. `fn_rs_dalam_radius()` — Mencari rumah sakit dalam radius meter tertentu dari titik kejadian (`ST_DWithin`, `ST_Distance`, `ST_Transform`).
3. `fn_bottleneck_sekitar_titik()` — Mengidentifikasi titik *bottleneck* perlintasan rel KA di sekitar lokasi (`ST_DWithin`, `ST_Distance`, `ST_Transform`).

---

## 04. Tampilan Antarmuka (User Interface)

> **Catatan:** Ganti placeholder gambar di bawah dengan *drag & drop* screenshot ke editor GitHub README (atau isi `src` dengan URL aset gambar).

### A. Mode Desktop
<!-- Paste screenshot Mode Desktop di bawah ini -->
<img width="1533" height="731" alt="image" src="https://github.com/user-attachments/assets/cbc7fa3d-7ff6-464f-918e-7cfbd3a8155f" />


### B. Mode Mobile
<!-- Paste screenshot Mode Mobile di bawah ini -->
<img width="446" height="722" alt="image" src="https://github.com/user-attachments/assets/90109927-6e35-4cb5-b0cb-4d0aec23151d" />


---

## 05. Galeri Fitur

### 1. Pilihan Basemap (4 Layer Peta Dasar)
| **Esri Street Map** | **Esri World Imagery** | **OpenStreetMap** | **OpenTopoMap** |
|---|---|---|---|
| <img width="1533" height="773" alt="image" src="https://github.com/user-attachments/assets/a1b7f311-ba5e-43ee-91b8-45ed49ecb508" > | <img width="1532" height="781" alt="image" src="https://github.com/user-attachments/assets/38510f3a-4481-4aca-ad8b-b4df9a40e26b" > | <img width="1535" height="777" alt="image" src="https://github.com/user-attachments/assets/8efd0b3d-acb2-4c2d-9336-3615cb5bffc9" > |<img width="1533" height="777" alt="image" src="https://github.com/user-attachments/assets/24e51f4f-8332-4fe6-893f-2baeaed4ba72" > |

### 2. Rute Layanan Kesehatan & Deteksi Bottleneck Rel KA 
<!-- Paste screenshot rute OSRM + bottleneck di bawah ini -->
<img width="1535" height="775" alt="image" src="https://github.com/user-attachments/assets/7647d2ee-2885-4587-be4e-aa9b8dc92552" />
<img width="1532" height="777" alt="image" src="https://github.com/user-attachments/assets/f8b800a1-bc35-4b66-b28f-02718701d6dc" />
<img width="1535" height="777" alt="image" src="https://github.com/user-attachments/assets/e674b36d-48b2-4806-a482-8ac22789f888" />

### 3. Persebaran Layanan
<!-- Paste screenshot Dashboard di bawah ini -->
<img width="1533" height="775" alt="image" src="https://github.com/user-attachments/assets/bfcce123-f31b-4649-9a3b-d99515f6e4e0" />

### 4. Katalog Rumah Sakit Kementrian Kesehatan RI
<!-- Paste screenshot Katalog RS di bawah ini -->
<img width="1533" height="778" alt="image" src="https://github.com/user-attachments/assets/5a52c377-a16d-4c01-ba59-2bc3ca4b3814" />

### 5. Layanan OGC WMS / WFS
<!-- Paste screenshot halaman WMS/WFS di bawah ini -->
<img width="1530" height="777" alt="image" src="https://github.com/user-attachments/assets/058858a9-e9b3-4f1c-90c0-31f1ef5acb41" />

### 6. Ekspor Peta Kartografi A3 (PDF)
<!-- Paste screenshot hasil ekspor PDF A3 di bawah ini -->
<img width="1900" alt="Layout Peta Kartografi A3 PDF" src="<!-- URL_FITUR_PDF -->" />

### 7. Tentang & Metadata (`/tentang`)
<!-- Paste screenshot halaman Tentang & Metadata di bawah ini -->
<img width="1533" height="781" alt="image" src="https://github.com/user-attachments/assets/97168817-c50d-4352-b01c-d8678df8e0a8" />

---

## 06. Prasyarat & Cara Menjalankan

### Prasyarat
- **Python 3.10+**
- **PostgreSQL + ekstensi PostGIS** (database `geomedis_surabaya`)
- *(Opsional)* **GeoServer 3.0.x** + **Java JDK** dan **QGIS Desktop**

### 1. Instalasi Pustaka Python
Buka PowerShell di folder proyek (`D:\IIG TUBES\SHINY FOR PHYTON_V2`), lalu jalankan:

```powershell
pip install -r requirements.txt
```

### 2. Konfigurasi Database & `.env`
Buat file `.env` (atau set variabel lingkungan di PowerShell) sesuai konfigurasi PostgreSQL Anda:

```env
PGHOST=localhost
PGPORT=5432
PGUSER=postgres
PGPASSWORD=PASSWORD_POSTGRES_KAMU
PGDATABASE=geomedis_surabaya
```

#### Opsi A — Setup dari Skrip SQL & Impor Data
1. Buat database `geomedis_surabaya` di PostgreSQL.
2. Jalankan berurutan: `02. SQL/01_aktivasi_postgis.sql`, `02. SQL/02_tabel_dan_indeks.sql`, dan `02. SQL/04_views_functions.sql`.
3. Impor dataset dari `01. DATA/` ke PostGIS:

```powershell
python "03. SCRIPT\01_Program.py" --import-postgis
```

#### Opsi B — Pulihkan Langsung dari `backup.dump`
```powershell
$env:PGPASSWORD = "PASSWORD_POSTGRES_KAMU"
createdb -U postgres geomedis_surabaya
psql -U postgres -d geomedis_surabaya -c "CREATE EXTENSION postgis;"
pg_restore -U postgres -d geomedis_surabaya --no-owner "02. SQL\backup.dump"
```

### 3. Menjalankan Aplikasi WebGIS
Jalankan langsung melalui skrip utama:

```powershell
python "03. SCRIPT\01_Program.py"
```


Akses melalui browser di **`http://127.0.0.1:8000`** (`/peta`, `/dashboard`, `/katalog`, `/wms-wfs`, `/tentang`).

> **Catatan:** Jika PostgreSQL tidak aktif, aplikasi tetap berjalan normal menggunakan data statik di `01. DATA/` sebagai *fallback*.

### 4. Layanan WMS / WFS & API
Aplikasi sudah menyediakan endpoint OGC bawaan (`/geoserver/Geomedis/wms`, `/wfs`, `/ows`) yang siap dihubungkan ke **QGIS Desktop**, serta API REST di `/api/...`. Lihat dokumentasi lengkapnya di [PANDUAN_LAYANAN.md](./PANDUAN_LAYANAN.md).

---

## 07. Penulis & Kontributor

| **No.** | **Nama** | **NRP** |
|---:|---|---|
| 1 | Yurizka Salsabillah | `5016241034` |
| 2 | Aisha Clarissa Suwono | `5016241053` |
| 3 | Devya Laksmi Wardhani | `5016241075` |
| 4 | Avisa Azalia | `5016241098` |

**Mata Kuliah:** Tugas Besar Infrastruktur Informasi Geospasial (IIG)  
**Dosen Pengampu:** Mohammad Rohmaneo Darminto, S.T., M.Sc. (`NIP. 1990201911078`)  
**Institusi:** Departemen Teknik Geomatika, Fakultas Teknik Sipil, Perencanaan, dan Kebumian (FTSPK), Institut Teknologi Sepuluh Nopember (ITS), Surabaya.
