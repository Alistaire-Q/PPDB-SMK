/// Konstanta aplikasi PPDB SMK
class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'PPDB SMK Nusantara 1';
  static const String schoolName = 'SMK Nusantara 1';
  static const String schoolLogo =
      'assets/images/SMKNUSANTARA1C-removebg-preview.png';
  static const String appVersion = '1.0.0';
  static const String appDescription =
      'Aplikasi Penerimaan Peserta Didik Baru SMK Nusantara 1';
  static const String defaultTahunAjaran = '2027/2028';

  // Supabase public client configuration. Override with dart-defines as needed.
  // Never put the service_role key in the Flutter application.
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://lnommqlbqfqmylwumnzb.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_WFn88UUZKIXhqki_zE9Lhw_2oRkyh-_',
  );

  // Storage Buckets
  static const String bucketDokumen = 'dokumen-pendaftar';
  static const String bucketFoto = 'foto-pendaftar';

  // Pagination
  static const int pageSize = 20;

  // File Upload
  static const int maxFileSize = 5 * 1024 * 1024; // 5 MB
  static const List<String> allowedFileTypes = [
    'jpg',
    'jpeg',
    'png',
    'pdf',
  ];

  // Validation
  static const int minAge = 14;
  static const int maxAge = 21;
  static const int nisnLength = 10;
  static const int nikLength = 16;
}

/// Status pendaftaran
enum StatusPendaftaran {
  draft('Draft', 'Belum disubmit'),
  submitted('Disubmit', 'Menunggu verifikasi'),
  verifikasi('Verifikasi', 'Sedang diverifikasi'),
  revisi('Revisi', 'Perlu perbaikan berkas'),
  terverifikasi('Terverifikasi', 'Berkas lengkap & valid'),
  seleksi('Seleksi', 'Dalam proses seleksi'),
  diterima('Diterima', 'Selamat! Anda diterima'),
  tidakDiterima('Tidak Diterima', 'Maaf, Anda belum diterima'),
  cadangan('Cadangan', 'Masuk daftar cadangan'),
  daftarUlang('Daftar Ulang', 'Proses daftar ulang'),
  resmiDiterima('Resmi Diterima', 'Resmi menjadi siswa baru'),
  gugur('Gugur', 'Tidak melakukan daftar ulang');

  const StatusPendaftaran(this.label, this.deskripsi);
  final String label;
  final String deskripsi;
}

/// Jalur seleksi
enum JalurSeleksi {
  zonasi('Zonasi', 'Berdasarkan jarak domisili'),
  prestasiAkademik('Prestasi Akademik', 'Berdasarkan nilai rapor'),
  prestasiNonAkademik('Prestasi Non-Akademik', 'Berdasarkan piagam/sertifikat'),
  afirmasi('Afirmasi', 'Prioritas keluarga kurang mampu'),
  perpindahan('Perpindahan Tugas', 'Anak TNI/Polri/ASN pindah tugas');

  const JalurSeleksi(this.label, this.deskripsi);
  final String label;
  final String deskripsi;
}

/// Jenis dokumen yang perlu diupload
enum JenisDokumen {
  foto('Pas Foto', 'Pas foto 3x4 latar merah', true),
  ijazah('Ijazah/SKL', 'Ijazah atau Surat Keterangan Lulus', true),
  rapor('Rapor', 'Rapor semester 1-5', true),
  aktaKelahiran('Akta Kelahiran', 'Akta kelahiran', true),
  kartuKeluarga('Kartu Keluarga', 'Kartu Keluarga (KK)', true),
  tka('TKA', 'Tes Kemampuan Akademik', false),
  piagam('Piagam/Sertifikat', 'Piagam prestasi (jika jalur prestasi)', false),
  suratKeterangan(
      'Surat Keterangan', 'Surat keterangan tidak mampu/pindah tugas', false),

  // Nilai lama dipertahankan agar dokumen yang sudah tersimpan masih dapat
  // dibaca, tetapi tidak lagi ditampilkan di formulir.
  ktp('KTP Orang Tua', 'KTP ayah/ibu/wali', true, tampil: false),
  skhun('SKHUN', 'Surat Keterangan Hasil Ujian Nasional', false, tampil: false);

  const JenisDokumen(this.label, this.deskripsi, this.wajib,
      {this.tampil = true});
  final String label;
  final String deskripsi;
  final bool wajib;

  /// False untuk jenis dokumen lama yang tidak dipakai lagi.
  final bool tampil;
}

/// Role pengguna
enum UserRole {
  calonSiswa('Calon Siswa'),
  operator('Operator'),
  admin('Admin'),
  kepalaSekolah('Kepala Sekolah');

  const UserRole(this.label);
  final String label;
}

/// Status verifikasi dokumen
enum StatusVerifikasi {
  menunggu('Menunggu'),
  valid('Valid'),
  tidakValid('Tidak Valid');

  const StatusVerifikasi(this.label);
  final String label;
}

/// Status daftar ulang
enum StatusDaftarUlang {
  menunggu('Menunggu Konfirmasi'),
  dikonfirmasi('Dikonfirmasi'),
  gugur('Gugur');

  const StatusDaftarUlang(this.label);
  final String label;
}

/// Tingkat prestasi non-akademik
enum TingkatPrestasi {
  sekolah('Tingkat Sekolah', 20),
  kecamatan('Tingkat Kecamatan', 35),
  kabupaten('Tingkat Kabupaten/Kota', 55),
  provinsi('Tingkat Provinsi', 75),
  nasional('Tingkat Nasional', 90),
  internasional('Tingkat Internasional', 100);

  const TingkatPrestasi(this.label, this.poin);
  final String label;
  final int poin;
}
