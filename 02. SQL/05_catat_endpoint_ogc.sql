-- =============================================================================
-- 05_catat_endpoint_ogc.sql
-- Mencatat endpoint WMS dan WFS pada tabel dataset_metadata
-- (dibutuhkan pemeriksaan nomor 9 pada qa_akhir.sql)
-- Jalankan sekali setelah 02_tabel_dan_indeks.sql dan impor data selesai.
-- =============================================================================

ALTER TABLE dataset_metadata ADD COLUMN IF NOT EXISTS wms_url TEXT;
ALTER TABLE dataset_metadata ADD COLUMN IF NOT EXISTS wfs_url TEXT;

-- Alamat dasar lokal. Jika layanan sudah diterbitkan di server lain,
-- ganti bagian http://localhost:8080 dengan alamat server tersebut.
UPDATE dataset_metadata
SET wms_url = 'http://localhost:8080/geoserver/Geomedis/wms?service=WMS&request=GetCapabilities',
    wfs_url = 'http://localhost:8080/geoserver/Geomedis/wfs?service=WFS&request=GetCapabilities'
WHERE wms_url IS NULL OR wfs_url IS NULL;

SELECT kode_dataset, nama_dataset, wms_url FROM dataset_metadata ORDER BY kode_dataset;
