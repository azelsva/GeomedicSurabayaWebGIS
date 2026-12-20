-- =============================================================================
-- 06_hapus_geometri_kosong.sql  (OPSIONAL, jalankan bila qa_akhir.sql no. 6 = PERIKSA)
-- Menghapus segmen jalan yang geometrinya kosong (panjang 0 m), lalu
-- menyamakan jumlah fitur pada dataset_metadata.
-- Setelah dijalankan, buat ulang backup.dump supaya isinya sama dengan basis data.
-- =============================================================================

-- Lihat dulu baris yang akan dihapus
SELECT id, nama_jalan, panjang_m FROM jaringan_jalan WHERE geom IS NULL OR ST_IsEmpty(geom);

DELETE FROM jaringan_jalan WHERE geom IS NULL OR ST_IsEmpty(geom);

UPDATE dataset_metadata
SET jumlah_fitur = (SELECT COUNT(*) FROM jaringan_jalan),
    terakhir_diperbarui = NOW()
WHERE nama_dataset = 'jaringan_jalan';
