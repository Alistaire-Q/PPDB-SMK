import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/models/app_user.dart';
import 'package:ppdb_smk/core/models/daftar_ulang.dart';
import 'package:ppdb_smk/core/models/dokumen.dart';
import 'package:ppdb_smk/core/models/hasil_seleksi.dart';
import 'package:ppdb_smk/core/models/jurusan.dart';
import 'package:ppdb_smk/core/models/pendaftar.dart';
import 'package:ppdb_smk/core/models/pengumuman.dart';
import 'package:ppdb_smk/core/models/periode_ppdb.dart';
import 'package:ppdb_smk/core/models/statistik.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';

/// Data contoh yang tersimpan di memori untuk Mode Demo.
///
/// Dipakai ketika pengguna menekan "Lanjutkan Saja" di halaman login. Semua
/// service membaca data dari sini sehingga aplikasi tetap bisa dicoba tanpa
/// koneksi internet dan tanpa project Supabase yang sudah termigrasi.
///
/// Data hanya bertahan selama aplikasi berjalan (tidak ditulis ke server).
class DemoData {
  DemoData._();

  static const String userId = 'demo-user';
  static const String pendaftarId = 'demo-pendaftar';
  static const String periodeId = 'demo-periode-2027-1';

  static final DateTime _now = DateTime.now();

  // ---------------------------------------------------------------------------
  // Jurusan
  // ---------------------------------------------------------------------------
  static final List<Jurusan> jurusan = [
    const Jurusan(
      id: 'demo-jurusan-tjkt',
      kode: 'TJKT',
      nama: 'Teknik Jaringan Komputer dan Telekomunikasi',
      deskripsi:
          'Mempelajari instalasi jaringan komputer, administrasi server, '
          'keamanan jaringan, dan sistem telekomunikasi.',
      kuota: 72,
      terisi: 58,
      peminat: 94,
      urutan: 1,
    ),
    const Jurusan(
      id: 'demo-jurusan-pplg',
      kode: 'PPLG',
      nama: 'Pengembangan Perangkat Lunak dan Gim',
      deskripsi: 'Mempelajari pemrograman, pengembangan aplikasi web, mobile, '
          'desktop, dan pembuatan game.',
      kuota: 72,
      terisi: 65,
      peminat: 121,
      urutan: 2,
    ),
    const Jurusan(
      id: 'demo-jurusan-dkv',
      kode: 'DKV',
      nama: 'Desain Komunikasi Visual',
      deskripsi:
          'Mempelajari desain grafis, fotografi, videografi, animasi, dan '
          'media digital.',
      kuota: 72,
      terisi: 49,
      peminat: 83,
      urutan: 3,
    ),
    const Jurusan(
      id: 'demo-jurusan-akl',
      kode: 'AKL',
      nama: 'Akuntansi dan Keuangan Lembaga',
      deskripsi:
          'Mempelajari pencatatan transaksi keuangan, penyusunan laporan '
          'keuangan, perpajakan, dan audit.',
      kuota: 72,
      terisi: 44,
      peminat: 71,
      urutan: 4,
    ),
    const Jurusan(
      id: 'demo-jurusan-bdp',
      kode: 'BDP',
      nama: 'Bisnis Daring dan Pemasaran',
      deskripsi: 'Mempelajari pemasaran online, e-commerce, pengelolaan bisnis '
          'digital, dan strategi pemasaran.',
      kuota: 72,
      terisi: 38,
      peminat: 57,
      urutan: 5,
    ),
    const Jurusan(
      id: 'demo-jurusan-tb',
      kode: 'TB',
      nama: 'Tata Boga',
      deskripsi: 'Mempelajari teknik pengolahan makanan, pastry & bakery, tata '
          'hidang, dan manajemen restoran.',
      kuota: 36,
      terisi: 31,
      peminat: 52,
      urutan: 6,
    ),
    const Jurusan(
      id: 'demo-jurusan-ph',
      kode: 'PH',
      nama: 'Perhotelan',
      deskripsi:
          'Mempelajari manajemen perhotelan, front office, housekeeping, '
          'laundry, dan pelayanan tamu.',
      kuota: 36,
      terisi: 27,
      peminat: 40,
      urutan: 7,
    ),
    const Jurusan(
      id: 'demo-jurusan-mplb',
      kode: 'MPLB',
      nama: 'Manajemen Perkantoran dan Layanan Bisnis',
      deskripsi:
          'Mempelajari administrasi perkantoran, korespondensi, kearsipan, '
          'dan layanan bisnis.',
      kuota: 72,
      terisi: 35,
      peminat: 48,
      urutan: 8,
    ),
  ];

  static Jurusan? jurusanById(String id) {
    for (final item in jurusan) {
      if (item.id == id) return item;
    }
    return null;
  }

  static Jurusan? jurusanByKode(String kode) {
    for (final item in jurusan) {
      if (item.kode == kode) return item;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Periode PPDB
  // ---------------------------------------------------------------------------
  static final PeriodePpdb periodeAktif = PeriodePpdb(
    id: periodeId,
    tahunAjaran: '2027/2028',
    tanggalBuka: DateTime(2026, 11, 1),
    tanggalTutup: DateTime(2027, 1, 31),
    gelombang: 1,
    aktif: true,
    keterangan: 'Gelombang 1: jalur prestasi, zonasi, dan afirmasi.',
  );

  static final List<PeriodePpdb> periode = [
    periodeAktif,
    PeriodePpdb(
      id: 'demo-periode-2026-2',
      tahunAjaran: '2026/2027',
      tanggalBuka: DateTime(2026, 5, 1),
      tanggalTutup: DateTime(2026, 6, 30),
      gelombang: 2,
      aktif: false,
      keterangan: 'Gelombang 2 tahun ajaran 2026/2027 (sudah ditutup).',
    ),
  ];

  // ---------------------------------------------------------------------------
  // Pengumuman
  // ---------------------------------------------------------------------------
  static final List<Pengumuman> pengumuman = [
    Pengumuman(
      id: 'demo-pengumuman-1',
      judul: 'Pengumuman Hasil Seleksi Gelombang 1',
      konten: 'Hasil seleksi PPDB SMK Nusantara 1 Gelombang 1 tahun ajaran '
          '2027/2028 telah diumumkan. Peserta dapat melihat hasilnya pada menu '
          'Pengumuman dan segera melakukan daftar ulang bagi yang dinyatakan '
          'diterima.',
      tipe: 'hasil',
      status: 'dipublikasikan',
      publishedAt: _now.subtract(const Duration(days: 5)),
      createdAt: _now.subtract(const Duration(days: 5)),
    ),
    Pengumuman(
      id: 'demo-pengumuman-2',
      judul: 'Jadwal Daftar Ulang Peserta Diterima',
      konten:
          'Daftar ulang dilaksanakan pada 24 November sampai 5 Desember 2026 pukul '
          '08.00 sampai 15.00 WIB di aula sekolah. Membawa bukti konfirmasi daftar '
          'ulang yang dicetak dari aplikasi.',
      tipe: 'jadwal',
      status: 'dipublikasikan',
      publishedAt: _now.subtract(const Duration(days: 4)),
      createdAt: _now.subtract(const Duration(days: 4)),
    ),
    Pengumuman(
      id: 'demo-pengumuman-3',
      judul: 'Persyaratan Berkas Pendaftaran',
      konten:
          'Siapkan ijazah/SKL, rapor semester 1 sampai 5, akta kelahiran, kartu '
          'keluarga, KTP orang tua, dan pas foto 3x4 latar merah. Berkas '
          'diunggah melalui aplikasi sebelum batas pendaftaran.',
      tipe: 'umum',
      status: 'dipublikasikan',
      publishedAt: _now.subtract(const Duration(days: 12)),
      createdAt: _now.subtract(const Duration(days: 12)),
    ),
  ];

  // ---------------------------------------------------------------------------
  // Pendaftar contoh (sudah diterima agar semua layar punya isi)
  // ---------------------------------------------------------------------------
  static Pendaftar? pendaftar = Pendaftar(
    id: pendaftarId,
    userId: userId,
    noPendaftaran: 'PPDB-2027-0001',
    periodeId: periodeId,
    namaLengkap: 'Budi Santoso',
    nisn: '0051234567',
    nik: '3273011504100001',
    tempatLahir: 'Bandung',
    tanggalLahir: DateTime(2010, 4, 15),
    jenisKelamin: 'Laki-laki',
    agama: 'Islam',
    alamat: 'Jl. Cikutra No. 12',
    rt: '003',
    rw: '005',
    kelurahan: 'Cikutra',
    kecamatan: 'Cibeunying Kidul',
    kabupaten: 'Kota Bandung',
    provinsi: 'Jawa Barat',
    kodePos: '40124',
    noHp: '081234567890',
    email: 'demo@ppdb.local',
    namaAyah: 'Agus Santoso',
    pekerjaanAyah: 'Karyawan Swasta',
    noHpAyah: '081298765432',
    namaIbu: 'Siti Aminah',
    pekerjaanIbu: 'Ibu Rumah Tangga',
    noHpIbu: '081377788899',
    penghasilanOrtu: 'Rp 3.000.000 - Rp 5.000.000',
    statusTempatTinggal: 'Bersama orang tua',
    asalSekolah: 'SMP Negeri 5 Bandung',
    npsn: '20219281',
    alamatSekolah: 'Jl. Sumatra No. 40, Bandung',
    nilaiRataRata: 87.5,
    jurusan1Id: 'demo-jurusan-pplg',
    jalurSeleksi: JalurSeleksi.prestasiAkademik,
    prestasiLevel: TingkatPrestasi.kabupaten.name,
    prestasiPoin: TingkatPrestasi.kabupaten.poin,
    status: StatusPendaftaran.diterima,
    gelombang: 1,
    createdAt: _now.subtract(const Duration(days: 28)),
    updatedAt: _now.subtract(const Duration(days: 5)),
  );

  /// Simpan draft/submit ke memori (dipakai saat pengguna mencoba formulir).
  static Pendaftar simpanPendaftar(Pendaftar draft) {
    final saved = draft.copyWith(
      id: pendaftarId,
      userId: userId,
      noPendaftaran: draft.noPendaftaran ?? 'PPDB-2027-0002',
      periodeId: draft.periodeId ?? periodeId,
      gelombang: draft.gelombang ?? 1,
    );
    pendaftar = saved;
    return saved;
  }

  static void ubahStatus(StatusPendaftaran status) {
    pendaftar = pendaftar?.copyWith(status: status);
  }

  static void tambahStatusHistoryDemo(
    StatusPendaftaran status, {
    String? catatan,
  }) {
    statusHistory.add({
      'id': statusHistory.length + 1,
      'pendaftar_id': pendaftarId,
      'status': status.name,
      'catatan': catatan,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ---------------------------------------------------------------------------
  // Pendaftar milik akun lokal (dibuat lewat "Buat Akun Baru" tanpa backend)
  // ---------------------------------------------------------------------------
  static final Map<String, Pendaftar> _pendaftarLokal = {};

  static Pendaftar? get localPendaftar {
    final user = DemoSession.localUser;
    if (user == null) return null;
    return _pendaftarLokal[user.id];
  }

  static Pendaftar simpanPendaftarLokal(Pendaftar draft) {
    final user = DemoSession.localUser;
    final existing = user == null ? null : _pendaftarLokal[user.id];
    final saved = draft.copyWith(
      id: existing?.id ??
          'local-pendaftar-'
              '${user?.id ?? DateTime.now().microsecondsSinceEpoch}',
      userId: user?.id ?? draft.userId,
      noPendaftaran:
          draft.noPendaftaran ?? existing?.noPendaftaran ?? 'PPDB-2027-0002',
      periodeId: draft.periodeId ?? periodeId,
      gelombang: draft.gelombang ?? 1,
      createdAt: draft.createdAt ?? existing?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );
    if (user != null) _pendaftarLokal[user.id] = saved;
    return saved;
  }

  static void restoreLocalPendaftar(String userId, Map<String, dynamic> json) {
    _pendaftarLokal[userId] = Pendaftar.fromJson(json);
  }

  // ---------------------------------------------------------------------------
  // Riwayat status akun lokal (simulasi tahapan pada lembar disposisi)
  // ---------------------------------------------------------------------------
  static final Map<String, List<Map<String, dynamic>>> _statusHistoryLokal = {};

  static List<Map<String, dynamic>> get statusHistoryLokal {
    final user = DemoSession.localUser;
    if (user == null) return const [];
    return List<Map<String, dynamic>>.unmodifiable(
      _statusHistoryLokal[user.id] ?? const [],
    );
  }

  static void restoreLocalStatusHistory(
    String userId,
    List<Map<String, dynamic>> history,
  ) {
    _statusHistoryLokal[userId] = List<Map<String, dynamic>>.from(history);
  }

  static void tambahStatusHistoryLokal(
    StatusPendaftaran status, {
    String? catatan,
  }) {
    final user = DemoSession.localUser;
    if (user == null) return;
    final data = _pendaftarLokal[user.id];
    final list = _statusHistoryLokal.putIfAbsent(user.id, () => []);
    list.add({
      'id': list.length + 1,
      'pendaftar_id': data?.id ?? '',
      'status': status.name,
      'catatan': catatan,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ---------------------------------------------------------------------------
  // Daftar ulang akun lokal
  // ---------------------------------------------------------------------------
  static final Map<String, DaftarUlang> _daftarUlangLokal = {};

  static DaftarUlang? get daftarUlangLokal {
    final user = DemoSession.localUser;
    if (user == null) return null;
    return _daftarUlangLokal[user.id];
  }

  static void restoreLocalDaftarUlang(
    String userId,
    Map<String, dynamic> json,
  ) {
    _daftarUlangLokal[userId] = DaftarUlang.fromJson(json);
  }

  static DaftarUlang simpanDaftarUlangLokal(DaftarUlang data) {
    final user = DemoSession.localUser;
    if (user != null) _daftarUlangLokal[user.id] = data;
    return data;
  }

  /// Ambil (atau buat) data daftar ulang milik akun lokal yang sedang aktif.
  static DaftarUlang buatDaftarUlangLokal() {
    final user = DemoSession.localUser;
    final existing = user == null ? null : _daftarUlangLokal[user.id];
    if (existing != null) return existing;

    final data = DaftarUlang(
      id: 'local-daftar-ulang-'
          '${user?.id ?? DateTime.now().microsecondsSinceEpoch}',
      pendaftarId: localPendaftar?.id ?? '',
      batasWaktu: DateTime.now().add(const Duration(days: 7)),
      status: StatusDaftarUlang.menunggu,
      createdAt: DateTime.now(),
    );
    if (user != null) _daftarUlangLokal[user.id] = data;
    return data;
  }

  /// Konfirmasi daftar ulang lokal sekaligus menetapkan status akhir
  /// "Resmi Diterima" agar alur tidak berhenti di tahap menunggu.
  static DaftarUlang konfirmasiDaftarUlangLokal({String? catatan}) {
    final current = buatDaftarUlangLokal();
    final confirmed = DaftarUlang(
      id: current.id,
      pendaftarId: current.pendaftarId,
      konfirmasi: true,
      batasWaktu: current.batasWaktu,
      dikonfirmasiAt: DateTime.now(),
      status: StatusDaftarUlang.dikonfirmasi,
      buktiPath: current.buktiPath,
      catatan: catatan,
      createdAt: current.createdAt,
      updatedAt: DateTime.now(),
    );
    final user = DemoSession.localUser;
    if (user != null) _daftarUlangLokal[user.id] = confirmed;

    final pendaftar = localPendaftar;
    if (pendaftar != null) {
      simpanPendaftarLokal(
        pendaftar.copyWith(
          status: StatusPendaftaran.resmiDiterima,
          updatedAt: DateTime.now(),
        ),
      );
      tambahStatusHistoryLokal(
        StatusPendaftaran.resmiDiterima,
        catatan: 'Daftar ulang dikonfirmasi. Peserta resmi diterima.',
      );
    }
    return confirmed;
  }

  static Map<String, dynamic>? get localDetailMap {
    final data = localPendaftar;
    if (data == null) return null;
    final j1 = jurusanById(data.jurusan1Id);
    final j2 = data.jurusan2Id == null ? null : jurusanById(data.jurusan2Id!);
    return {
      ...data.toJson(),
      'id': data.id,
      'jurusan_1':
          j1 == null ? null : {'id': j1.id, 'kode': j1.kode, 'nama': j1.nama},
      'jurusan_2':
          j2 == null ? null : {'id': j2.id, 'kode': j2.kode, 'nama': j2.nama},
      'dokumen': const <Map<String, dynamic>>[],
      'hasil': null,
      'daftar_ulang': daftarUlangLokal == null
          ? const <Map<String, dynamic>>[]
          : [daftarUlangLokal!.toJson()],
      'status_history': statusHistoryLokal,
    };
  }

  // ---------------------------------------------------------------------------
  // Dokumen
  // ---------------------------------------------------------------------------
  static final List<Dokumen> dokumen = [
    for (final jenis in JenisDokumen.values)
      if (jenis.tampil &&
          jenis != JenisDokumen.piagam &&
          jenis != JenisDokumen.suratKeterangan)
        Dokumen(
          id: 'demo-dok-${jenis.name}',
          pendaftarId: pendaftarId,
          jenisDokumen: jenis,
          filePath: 'demo/${jenis.name}.pdf',
          fileName: '${jenis.name}.pdf',
          fileSize: 245760,
          statusVerifikasi: StatusVerifikasi.valid,
          uploadedAt: _now.subtract(const Duration(days: 20)),
          verifiedAt: _now.subtract(const Duration(days: 18)),
        ),
    Dokumen(
      id: 'demo-dok-piagam',
      pendaftarId: pendaftarId,
      jenisDokumen: JenisDokumen.piagam,
      filePath: 'demo/piagam.pdf',
      fileName: 'piagam_juara_2.pdf',
      fileSize: 318000,
      statusVerifikasi: StatusVerifikasi.valid,
      uploadedAt: _now.subtract(const Duration(days: 20)),
      verifiedAt: _now.subtract(const Duration(days: 18)),
    ),
  ];

  // ---------------------------------------------------------------------------
  // Hasil seleksi
  // ---------------------------------------------------------------------------
  static final Map<String, dynamic> hasilMap = {
    'id': 'demo-hasil-1',
    'pendaftar_id': pendaftarId,
    'skor_akhir': 87.5,
    'skor_zonasi': 0,
    'skor_prestasi': 88.0,
    'skor_afirmasi': 0,
    'peringkat': 3,
    'status_diterima': 'diterima',
    'jurusan_diterima_id': 'demo-jurusan-pplg',
    'keterangan': 'Diterima melalui jalur prestasi akademik.',
    'diumumkan_at': _now.subtract(const Duration(days: 5)).toIso8601String(),
    'created_at': _now.subtract(const Duration(days: 6)).toIso8601String(),
    'jurusan': {
      'id': 'demo-jurusan-pplg',
      'kode': 'PPLG',
      'nama': 'Pengembangan Perangkat Lunak dan Gim',
    },
  };

  static HasilSeleksi get hasilSeleksi => HasilSeleksi.fromJson(hasilMap);

  // ---------------------------------------------------------------------------
  // Daftar ulang
  // ---------------------------------------------------------------------------
  static DaftarUlang? daftarUlang = DaftarUlang(
    id: 'demo-daftar-ulang-1',
    pendaftarId: pendaftarId,
    konfirmasi: false,
    batasWaktu: _now.add(const Duration(days: 7)),
    status: StatusDaftarUlang.menunggu,
    createdAt: _now.subtract(const Duration(days: 5)),
  );

  static void konfirmasiDaftarUlang({String? catatan}) {
    daftarUlang = DaftarUlang(
      id: daftarUlang?.id ?? 'demo-daftar-ulang-1',
      pendaftarId: pendaftarId,
      konfirmasi: true,
      batasWaktu: daftarUlang?.batasWaktu,
      dikonfirmasiAt: DateTime.now(),
      status: StatusDaftarUlang.dikonfirmasi,
      buktiPath: daftarUlang?.buktiPath,
      catatan: catatan,
      createdAt: daftarUlang?.createdAt,
      updatedAt: DateTime.now(),
    );
    ubahStatus(StatusPendaftaran.resmiDiterima);
    tambahStatusHistoryDemo(
      StatusPendaftaran.resmiDiterima,
      catatan: 'Daftar ulang dikonfirmasi. Peserta resmi diterima.',
    );
  }

  // ---------------------------------------------------------------------------
  // Riwayat status
  // ---------------------------------------------------------------------------
  static final List<Map<String, dynamic>> statusHistory = [
    {
      'id': 1,
      'pendaftar_id': pendaftarId,
      'status': 'submitted',
      'catatan': 'Pendaftaran dikirim oleh calon siswa.',
      'created_at': _now.subtract(const Duration(days: 28)).toIso8601String(),
    },
    {
      'id': 2,
      'pendaftar_id': pendaftarId,
      'status': 'verifikasi',
      'catatan': 'Berkas sedang diperiksa panitia PPDB.',
      'created_at': _now.subtract(const Duration(days: 26)).toIso8601String(),
    },
    {
      'id': 3,
      'pendaftar_id': pendaftarId,
      'status': 'terverifikasi',
      'catatan': 'Seluruh berkas dinyatakan lengkap dan valid.',
      'created_at': _now.subtract(const Duration(days: 22)).toIso8601String(),
    },
    {
      'id': 4,
      'pendaftar_id': pendaftarId,
      'status': 'seleksi',
      'catatan': 'Peserta masuk proses perhitungan skor seleksi.',
      'created_at': _now.subtract(const Duration(days: 12)).toIso8601String(),
    },
    {
      'id': 5,
      'pendaftar_id': pendaftarId,
      'status': 'diterima',
      'catatan': 'Diterima di PPLG melalui jalur prestasi akademik.',
      'created_at': _now.subtract(const Duration(days: 5)).toIso8601String(),
    },
  ];

  /// Baris detail pendaftar lengkap (meniru hasil join Supabase).
  static Map<String, dynamic>? get detailMap {
    final data = pendaftar;
    if (data == null) return null;
    final j1 = jurusanById(data.jurusan1Id);
    final j2 = data.jurusan2Id == null ? null : jurusanById(data.jurusan2Id!);
    return {
      ...data.toJson(),
      'id': data.id,
      'jurusan_1':
          j1 == null ? null : {'id': j1.id, 'kode': j1.kode, 'nama': j1.nama},
      'jurusan_2':
          j2 == null ? null : {'id': j2.id, 'kode': j2.kode, 'nama': j2.nama},
      'dokumen': dokumen.map((item) => item.toJson()).toList(),
      'hasil': hasilMap,
      'daftar_ulang': daftarUlang == null
          ? const <Map<String, dynamic>>[]
          : [daftarUlang!.toJson()],
      'status_history': statusHistory,
    };
  }

  /// Baris ringkas untuk daftar admin/dashboard.
  static List<Map<String, dynamic>> get ringkasanPendaftar {
    final data = pendaftar;
    if (data == null) return const [];
    final j1 = jurusanById(data.jurusan1Id);
    final j2 = data.jurusan2Id == null ? null : jurusanById(data.jurusan2Id!);
    return [
      {
        ...data.toJson(),
        'id': data.id,
        'jurusan_1':
            j1 == null ? null : {'id': j1.id, 'kode': j1.kode, 'nama': j1.nama},
        'jurusan_2':
            j2 == null ? null : {'id': j2.id, 'kode': j2.kode, 'nama': j2.nama},
        'hasil': hasilMap,
      },
    ];
  }

  // ---------------------------------------------------------------------------
  // Notifikasi
  // ---------------------------------------------------------------------------
  static final List<Map<String, dynamic>> notifikasi = [
    {
      'id': 'demo-notif-1',
      'user_id': userId,
      'title': 'Selamat, Anda diterima!',
      'body': 'Anda dinyatakan diterima di PPLG. Segera lakukan daftar ulang '
          'sebelum 5 Desember 2026.',
      'is_read': false,
      'created_at': _now.subtract(const Duration(days: 5)).toIso8601String(),
    },
    {
      'id': 'demo-notif-2',
      'user_id': userId,
      'title': 'Berkas terverifikasi',
      'body': 'Semua berkas persyaratan Anda sudah diverifikasi oleh panitia.',
      'is_read': false,
      'created_at': _now.subtract(const Duration(days: 22)).toIso8601String(),
    },
    {
      'id': 'demo-notif-3',
      'user_id': userId,
      'title': 'Pendaftaran berhasil dikirim',
      'body':
          'Nomor pendaftaran Anda PPDB-2027-0001. Pantau status secara berkala.',
      'is_read': true,
      'created_at': _now.subtract(const Duration(days: 28)).toIso8601String(),
    },
  ];

  static int get notifikasiBelumDibaca =>
      notifikasi.where((item) => item['is_read'] == false).length;

  static void tandaiNotifikasiDibaca(String id) {
    for (final item in notifikasi) {
      if (item['id'] == id) item['is_read'] = true;
    }
  }

  static void tandaiSemuaNotifikasiDibaca() {
    for (final item in notifikasi) {
      item['is_read'] = true;
    }
  }

  // ---------------------------------------------------------------------------
  // Pengaturan
  // ---------------------------------------------------------------------------
  static final Map<String, String> pengaturan = {
    'nama_sekolah': AppConstants.schoolName,
    'tahun_ajaran': '2027/2028',
    'alamat_sekolah': 'Jl. Cikutra No. 12, Kota Bandung, Jawa Barat',
    'telepon': '(022) 1234567',
    'email': 'ppdb@smknusantara1.sch.id',
    'website': 'https://smknusantara1.sch.id',
    'kepala_sekolah': 'Drs. H. Ahmad Fauzi, M.Pd.',
    'kuota_total': '504',
    'biaya_pendaftaran': '0',
    'pengumuman_aktif': 'true',
  };

  // ---------------------------------------------------------------------------
  // Statistik dashboard (admin)
  // ---------------------------------------------------------------------------
  static final DashboardStatistik statistik = DashboardStatistik(
    totalPendaftar: 128,
    menungguVerifikasi: 14,
    sedangVerifikasi: 9,
    terverifikasi: 82,
    diterima: 61,
    tidakDiterima: 12,
    cadangan: 9,
    daftarUlang: 38,
    totalJurusan: jurusan.length,
    totalKuota: jurusan.fold(0, (total, item) => total + item.kuota),
  );

  static List<StatistikHarian> get statistikHarian {
    const jumlah = [8, 14, 11, 19, 16, 22, 18];
    return [
      for (var i = 0; i < jumlah.length; i++)
        StatistikHarian(
          tanggal: _now.subtract(Duration(days: jumlah.length - 1 - i)),
          jumlah: jumlah[i],
        ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Pengguna
  // ---------------------------------------------------------------------------
  static final List<AppUser> users = [
    const AppUser(
      id: userId,
      email: 'demo@ppdb.local',
      namaLengkap: 'Budi Santoso',
      role: UserRole.calonSiswa,
      noHp: '081234567890',
    ),
    const AppUser(
      id: 'demo-admin',
      email: 'admin@smknusantara1.sch.id',
      namaLengkap: 'Admin PPDB',
      role: UserRole.admin,
    ),
    const AppUser(
      id: 'demo-operator',
      email: 'operator@smknusantara1.sch.id',
      namaLengkap: 'Operator PPDB',
      role: UserRole.operator,
    ),
    const AppUser(
      id: 'demo-kepsek',
      email: 'kepsek@smknusantara1.sch.id',
      namaLengkap: 'Drs. H. Ahmad Fauzi, M.Pd.',
      role: UserRole.kepalaSekolah,
    ),
  ];

  static AppUser get currentUser {
    final local = DemoSession.localUser;
    if (local != null) return local;
    return users.firstWhere((user) => user.id == DemoSession.demoUserId);
  }
}
