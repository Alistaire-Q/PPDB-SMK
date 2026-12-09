-- Dokumen TKA menggantikan SKHUN pada formulir pendaftaran.
-- Nilai lama (ktp, skhun) tetap dipertahankan agar data yang sudah ada
-- masih dapat dibaca, tetapi aplikasi tidak lagi menawarkannya.
alter type public.jenis_dokumen add value if not exists 'tka';
