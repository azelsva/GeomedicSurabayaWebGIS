-- =============================================================================
-- qa_akhir.sql
-- QA akhir basis data geomedis_surabaya: sembilan pemeriksaan sekaligus.
-- Setiap baris diberi status OK atau PERIKSA.
--
-- Cara menjalankan (Windows, dari folder proyek):
--   psql -d geomedis_surabaya -f "02. SQL\qa_akhir.sql"
-- Untuk basis data hasil pulih (pg_restore), ganti nama basis datanya.
-- =============================================================================

\pset format aligned
\pset border 2
\echo
\echo === QA AKHIR BASIS DATA ===

WITH tabel_spasial AS (
    SELECT f_table_name AS tabel, srid, type
    FROM geometry_columns
    WHERE f_table_schema = 'public'
),
-- Jumlah fitur sebenarnya pada setiap tabel
hitung AS (
    SELECT 'wilayah_kecamatan' AS tabel, COUNT(*) AS n FROM wilayah_kecamatan
    UNION ALL SELECT 'rumah_sakit',      COUNT(*) FROM rumah_sakit
    UNION ALL SELECT 'titik_bottleneck', COUNT(*) FROM titik_bottleneck
    UNION ALL SELECT 'jaringan_jalan',   COUNT(*) FROM jaringan_jalan
    UNION ALL SELECT 'rel_ka',           COUNT(*) FROM rel_ka
),
-- Geometri bermasalah (null, kosong, atau tidak valid)
geom_bermasalah AS (
    SELECT 'wilayah_kecamatan' AS tabel,
           COUNT(*) FILTER (WHERE geom IS NULL OR ST_IsEmpty(geom) OR NOT ST_IsValid(geom)) AS n
    FROM wilayah_kecamatan
    UNION ALL SELECT 'rumah_sakit',
           COUNT(*) FILTER (WHERE geom IS NULL OR ST_IsEmpty(geom) OR NOT ST_IsValid(geom)) FROM rumah_sakit
    UNION ALL SELECT 'titik_bottleneck',
           COUNT(*) FILTER (WHERE geom IS NULL OR ST_IsEmpty(geom) OR NOT ST_IsValid(geom)) FROM titik_bottleneck
    UNION ALL SELECT 'jaringan_jalan',
           COUNT(*) FILTER (WHERE geom IS NULL OR ST_IsEmpty(geom) OR NOT ST_IsValid(geom)) FROM jaringan_jalan
    UNION ALL SELECT 'rel_ka',
           COUNT(*) FILTER (WHERE geom IS NULL OR ST_IsEmpty(geom) OR NOT ST_IsValid(geom)) FROM rel_ka
),
-- Tabel yang menjadi cakupan pemeriksaan
daftar AS (
    SELECT unnest(ARRAY['wilayah_kecamatan','rumah_sakit','titik_bottleneck','jaringan_jalan','rel_ka']) AS tabel
),
-- Tabel tanpa primary key
tanpa_pk AS (
    SELECT d.tabel
    FROM daftar d
    WHERE NOT EXISTS (
        SELECT 1
        FROM pg_index i
        WHERE i.indrelid = ('public.' || d.tabel)::regclass AND i.indisprimary
    )
),
-- Tabel tanpa indeks GiST
tanpa_gist AS (
    SELECT d.tabel
    FROM daftar d
    WHERE NOT EXISTS (
        SELECT 1
        FROM pg_indexes x
        WHERE x.schemaname = 'public'
          AND x.tablename = d.tabel
          AND x.indexdef ILIKE '%USING gist%'
    )
),
-- SRID atau tipe geometri yang tidak sesuai rancangan (EPSG:32749)
srid_tipe_salah AS (
    SELECT tabel
    FROM tabel_spasial
    WHERE tabel IN (SELECT tabel FROM daftar)
      AND (srid <> 32749
           OR (tabel = 'wilayah_kecamatan' AND type <> 'MULTIPOLYGON')
           OR (tabel IN ('rumah_sakit','titik_bottleneck') AND type <> 'POINT')
           OR (tabel IN ('jaringan_jalan','rel_ka') AND type <> 'MULTILINESTRING'))
),
-- Selisih jumlah fitur antara metadata dan tabel sebenarnya
selisih_metadata AS (
    SELECT m.kode_dataset, m.nama_dataset, m.jumlah_fitur, h.n
    FROM dataset_metadata m
    JOIN hitung h ON h.tabel = m.nama_dataset
    WHERE m.jumlah_fitur <> h.n
),
-- Tabel yang belum tercatat pada dataset_metadata
belum_tercatat AS (
    SELECT d.tabel
    FROM daftar d
    WHERE NOT EXISTS (SELECT 1 FROM dataset_metadata m WHERE m.nama_dataset = d.tabel)
),
-- Metadata wajib yang kosong
metadata_kosong AS (
    SELECT kode_dataset
    FROM dataset_metadata
    WHERE COALESCE(TRIM(nama_dataset), '') = ''
       OR COALESCE(TRIM(tipe_geometri), '') = ''
       OR COALESCE(TRIM(sumber_instansi), '') = ''
       OR COALESCE(TRIM(crs_penyimpanan), '') = ''
       OR COALESCE(TRIM(fungsi), '') = ''
       OR jumlah_fitur IS NULL
),
-- Dataset tanpa endpoint WMS (kolom wms_url dibuat oleh 05_catat_endpoint_ogc.sql)
tanpa_wms AS (
    SELECT kode_dataset
    FROM dataset_metadata
    WHERE COALESCE(TRIM(to_jsonb(dataset_metadata) ->> 'wms_url'), '') = ''
)
SELECT * FROM (
    SELECT 1 AS no, 'Jumlah tabel spasial (target 5)' AS pemeriksaan,
           (SELECT COUNT(*) FROM tabel_spasial WHERE tabel IN (SELECT tabel FROM daftar))::text AS hasil,
           CASE WHEN (SELECT COUNT(*) FROM tabel_spasial WHERE tabel IN (SELECT tabel FROM daftar)) = 5
                THEN 'OK' ELSE 'PERIKSA' END AS status
    UNION ALL
    SELECT 2, 'Primary key pada setiap tabel',
           CASE WHEN (SELECT COUNT(*) FROM tanpa_pk) = 0 THEN 'semua tabel punya PK'
                ELSE 'tanpa PK: ' || (SELECT string_agg(tabel, ', ') FROM tanpa_pk) END,
           CASE WHEN (SELECT COUNT(*) FROM tanpa_pk) = 0 THEN 'OK' ELSE 'PERIKSA' END
    UNION ALL
    SELECT 3, 'Indeks GiST pada setiap tabel spasial',
           CASE WHEN (SELECT COUNT(*) FROM tanpa_gist) = 0 THEN 'semua tabel punya GiST'
                ELSE 'tanpa GiST: ' || (SELECT string_agg(tabel, ', ') FROM tanpa_gist) END,
           CASE WHEN (SELECT COUNT(*) FROM tanpa_gist) = 0 THEN 'OK' ELSE 'PERIKSA' END
    UNION ALL
    SELECT 4, 'SRID 32749 dan tipe geometri',
           CASE WHEN (SELECT COUNT(*) FROM srid_tipe_salah) = 0 THEN 'sesuai rancangan'
                ELSE 'tidak sesuai: ' || (SELECT string_agg(tabel, ', ') FROM srid_tipe_salah) END,
           CASE WHEN (SELECT COUNT(*) FROM srid_tipe_salah) = 0 THEN 'OK' ELSE 'PERIKSA' END
    UNION ALL
    SELECT 5, 'Jumlah fitur sama dengan metadata',
           CASE WHEN (SELECT COUNT(*) FROM selisih_metadata) = 0
                THEN (SELECT string_agg(tabel || '=' || n, ', ' ORDER BY tabel) FROM hitung)
                ELSE 'selisih: ' || (SELECT string_agg(nama_dataset || ' (metadata ' || jumlah_fitur || ', tabel ' || n || ')', '; ') FROM selisih_metadata) END,
           CASE WHEN (SELECT COUNT(*) FROM selisih_metadata) = 0 THEN 'OK' ELSE 'PERIKSA' END
    UNION ALL
    SELECT 6, 'Geometri null, kosong, atau tidak valid',
           (SELECT COALESCE(SUM(n), 0) FROM geom_bermasalah)::text || ' geometri bermasalah',
           CASE WHEN (SELECT COALESCE(SUM(n), 0) FROM geom_bermasalah) = 0 THEN 'OK' ELSE 'PERIKSA' END
    UNION ALL
    SELECT 7, 'Setiap tabel tercatat di dataset_metadata',
           CASE WHEN (SELECT COUNT(*) FROM belum_tercatat) = 0 THEN 'semua tercatat'
                ELSE 'belum tercatat: ' || (SELECT string_agg(tabel, ', ') FROM belum_tercatat) END,
           CASE WHEN (SELECT COUNT(*) FROM belum_tercatat) = 0 THEN 'OK' ELSE 'PERIKSA' END
    UNION ALL
    SELECT 8, 'Elemen metadata wajib lengkap',
           CASE WHEN (SELECT COUNT(*) FROM metadata_kosong) = 0 THEN 'tidak ada elemen kosong'
                ELSE 'ada elemen kosong pada: ' || (SELECT string_agg(kode_dataset, ', ') FROM metadata_kosong) END,
           CASE WHEN (SELECT COUNT(*) FROM metadata_kosong) = 0 THEN 'OK' ELSE 'PERIKSA' END
    UNION ALL
    SELECT 9, 'Endpoint WMS sudah tercatat',
           CASE WHEN (SELECT COUNT(*) FROM tanpa_wms) = 0 THEN 'semua dataset punya endpoint'
                ELSE 'belum ada endpoint: ' || (SELECT string_agg(kode_dataset, ', ') FROM tanpa_wms) END,
           CASE WHEN (SELECT COUNT(*) FROM tanpa_wms) = 0 THEN 'OK' ELSE 'PERIKSA' END
) hasil_qa
ORDER BY no;

\echo
\echo Ringkasan: semua baris harus berstatus OK sebelum penyerahan.
