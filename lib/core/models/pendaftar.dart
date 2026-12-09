import 'package:ppdb_smk/core/constants/app_constants.dart';

/// Model data pendaftar (calon siswa)
class Pendaftar {
  final String? id;
  final String? userId;
  final String? noPendaftaran;
  final String? periodeId;

  // Data Pribadi
  final String namaLengkap;
  final String nisn;
  final String nik;
  final String tempatLahir;
  final DateTime tanggalLahir;
  final String jenisKelamin;
  final String agama;
  final String alamat;
  final String rt;
  final String rw;
  final String kelurahan;
  final String kecamatan;
  final String kabupaten;
  final String provinsi;
  final String kodePos;
  final String noHp;
  final String email;

  // Data Orang Tua
  final String namaAyah;
  final String pekerjaanAyah;
  final String noHpAyah;
  final String namaIbu;
  final String pekerjaanIbu;
  final String noHpIbu;
  final String? namaWali;
  final String? pekerjaanWali;
  final String? noHpWali;
  final String penghasilanOrtu;
  final String statusTempatTinggal;

  // Data Asal Sekolah
  final String asalSekolah;
  final String npsn;
  final String alamatSekolah;
  final double nilaiRataRata;

  // Pilihan Jurusan
  final String jurusan1Id;
  final String? jurusan2Id;
  final JalurSeleksi jalurSeleksi;

  // Data pendukung seleksi
  final double? jarakKm;
  final String? prestasiLevel;
  final int prestasiPoin;

  // Status
  final StatusPendaftaran status;
  final int? gelombang;
  final String? fotoUrl;
  final String? catatan;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Pendaftar({
    this.id,
    this.userId,
    this.noPendaftaran,
    this.periodeId,
    required this.namaLengkap,
    required this.nisn,
    required this.nik,
    required this.tempatLahir,
    required this.tanggalLahir,
    required this.jenisKelamin,
    required this.agama,
    required this.alamat,
    required this.rt,
    required this.rw,
    required this.kelurahan,
    required this.kecamatan,
    required this.kabupaten,
    required this.provinsi,
    required this.kodePos,
    required this.noHp,
    required this.email,
    required this.namaAyah,
    required this.pekerjaanAyah,
    required this.noHpAyah,
    required this.namaIbu,
    required this.pekerjaanIbu,
    required this.noHpIbu,
    this.namaWali,
    this.pekerjaanWali,
    this.noHpWali,
    required this.penghasilanOrtu,
    this.statusTempatTinggal = 'Bersama orang tua',
    required this.asalSekolah,
    required this.npsn,
    required this.alamatSekolah,
    required this.nilaiRataRata,
    required this.jurusan1Id,
    this.jurusan2Id,
    required this.jalurSeleksi,
    this.jarakKm,
    this.prestasiLevel,
    this.prestasiPoin = 0,
    this.status = StatusPendaftaran.draft,
    this.gelombang,
    this.fotoUrl,
    this.catatan,
    this.createdAt,
    this.updatedAt,
  });

  /// Create from Supabase JSON
  factory Pendaftar.fromJson(Map<String, dynamic> json) {
    return Pendaftar(
      id: json['id'] as String?,
      userId: json['user_id'] as String?,
      noPendaftaran: json['no_pendaftaran'] as String?,
      periodeId: json['periode_id'] as String?,
      namaLengkap: json['nama_lengkap'] as String,
      nisn: json['nisn'] as String,
      nik: json['nik'] as String,
      tempatLahir: json['tempat_lahir'] as String,
      tanggalLahir: DateTime.parse(json['tanggal_lahir'] as String),
      jenisKelamin: json['jenis_kelamin'] as String,
      agama: json['agama'] as String,
      alamat: json['alamat'] as String,
      rt: json['rt'] as String,
      rw: json['rw'] as String,
      kelurahan: json['kelurahan'] as String,
      kecamatan: json['kecamatan'] as String,
      kabupaten: json['kabupaten'] as String,
      provinsi: json['provinsi'] as String,
      kodePos: json['kode_pos'] as String,
      noHp: json['no_hp'] as String,
      email: json['email'] as String,
      namaAyah: json['nama_ayah'] as String,
      pekerjaanAyah: json['pekerjaan_ayah'] as String,
      noHpAyah: json['no_hp_ayah'] as String,
      namaIbu: json['nama_ibu'] as String,
      pekerjaanIbu: json['pekerjaan_ibu'] as String,
      noHpIbu: json['no_hp_ibu'] as String,
      namaWali: json['nama_wali'] as String?,
      pekerjaanWali: json['pekerjaan_wali'] as String?,
      noHpWali: json['no_hp_wali'] as String?,
      penghasilanOrtu: json['penghasilan_ortu'] as String,
      statusTempatTinggal:
          json['status_tempat_tinggal'] as String? ?? 'Bersama orang tua',
      asalSekolah: json['asal_sekolah'] as String,
      npsn: json['npsn'] as String,
      alamatSekolah: json['alamat_sekolah'] as String,
      nilaiRataRata: (json['nilai_rata_rata'] as num).toDouble(),
      jurusan1Id: json['jurusan_1_id'] as String,
      jurusan2Id: json['jurusan_2_id'] as String?,
      jalurSeleksi: JalurSeleksi.values.firstWhere(
        (e) => e.name == json['jalur_seleksi'],
        orElse: () => JalurSeleksi.prestasiAkademik,
      ),
      jarakKm: (json['jarak_km'] as num?)?.toDouble(),
      prestasiLevel: json['prestasi_level'] as String?,
      prestasiPoin: (json['prestasi_poin'] as num?)?.toInt() ?? 0,
      status: StatusPendaftaran.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => StatusPendaftaran.draft,
      ),
      gelombang: json['gelombang'] as int?,
      fotoUrl: json['foto_url'] as String?,
      catatan: json['catatan'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  /// Convert to JSON for Supabase
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (noPendaftaran != null) 'no_pendaftaran': noPendaftaran,
      if (periodeId != null) 'periode_id': periodeId,
      'nama_lengkap': namaLengkap,
      'nisn': nisn,
      'nik': nik,
      'tempat_lahir': tempatLahir,
      'tanggal_lahir': tanggalLahir.toIso8601String().split('T').first,
      'jenis_kelamin': jenisKelamin,
      'agama': agama,
      'alamat': alamat,
      'rt': rt,
      'rw': rw,
      'kelurahan': kelurahan,
      'kecamatan': kecamatan,
      'kabupaten': kabupaten,
      'provinsi': provinsi,
      'kode_pos': kodePos,
      'no_hp': noHp,
      'email': email,
      'nama_ayah': namaAyah,
      'pekerjaan_ayah': pekerjaanAyah,
      'no_hp_ayah': noHpAyah,
      'nama_ibu': namaIbu,
      'pekerjaan_ibu': pekerjaanIbu,
      'no_hp_ibu': noHpIbu,
      'nama_wali': namaWali,
      'pekerjaan_wali': pekerjaanWali,
      'no_hp_wali': noHpWali,
      'penghasilan_ortu': penghasilanOrtu,
      'status_tempat_tinggal': statusTempatTinggal,
      'asal_sekolah': asalSekolah,
      'npsn': npsn,
      'alamat_sekolah': alamatSekolah,
      'nilai_rata_rata': nilaiRataRata,
      'jurusan_1_id': jurusan1Id,
      'jurusan_2_id': jurusan2Id,
      'jalur_seleksi': jalurSeleksi.name,
      'jarak_km': jarakKm,
      'prestasi_level': prestasiLevel,
      'prestasi_poin': prestasiPoin,
      'status': status.name,
      'gelombang': gelombang,
      'foto_url': fotoUrl,
      'catatan': catatan,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  /// CopyWith for immutable updates
  Pendaftar copyWith({
    String? id,
    String? userId,
    String? noPendaftaran,
    String? periodeId,
    String? namaLengkap,
    String? nisn,
    String? nik,
    String? tempatLahir,
    DateTime? tanggalLahir,
    String? jenisKelamin,
    String? agama,
    String? alamat,
    String? rt,
    String? rw,
    String? kelurahan,
    String? kecamatan,
    String? kabupaten,
    String? provinsi,
    String? kodePos,
    String? noHp,
    String? email,
    String? namaAyah,
    String? pekerjaanAyah,
    String? noHpAyah,
    String? namaIbu,
    String? pekerjaanIbu,
    String? noHpIbu,
    String? namaWali,
    String? pekerjaanWali,
    String? noHpWali,
    String? penghasilanOrtu,
    String? statusTempatTinggal,
    String? asalSekolah,
    String? npsn,
    String? alamatSekolah,
    double? nilaiRataRata,
    String? jurusan1Id,
    String? jurusan2Id,
    JalurSeleksi? jalurSeleksi,
    double? jarakKm,
    String? prestasiLevel,
    int? prestasiPoin,
    StatusPendaftaran? status,
    int? gelombang,
    String? fotoUrl,
    String? catatan,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Pendaftar(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      noPendaftaran: noPendaftaran ?? this.noPendaftaran,
      periodeId: periodeId ?? this.periodeId,
      namaLengkap: namaLengkap ?? this.namaLengkap,
      nisn: nisn ?? this.nisn,
      nik: nik ?? this.nik,
      tempatLahir: tempatLahir ?? this.tempatLahir,
      tanggalLahir: tanggalLahir ?? this.tanggalLahir,
      jenisKelamin: jenisKelamin ?? this.jenisKelamin,
      agama: agama ?? this.agama,
      alamat: alamat ?? this.alamat,
      rt: rt ?? this.rt,
      rw: rw ?? this.rw,
      kelurahan: kelurahan ?? this.kelurahan,
      kecamatan: kecamatan ?? this.kecamatan,
      kabupaten: kabupaten ?? this.kabupaten,
      provinsi: provinsi ?? this.provinsi,
      kodePos: kodePos ?? this.kodePos,
      noHp: noHp ?? this.noHp,
      email: email ?? this.email,
      namaAyah: namaAyah ?? this.namaAyah,
      pekerjaanAyah: pekerjaanAyah ?? this.pekerjaanAyah,
      noHpAyah: noHpAyah ?? this.noHpAyah,
      namaIbu: namaIbu ?? this.namaIbu,
      pekerjaanIbu: pekerjaanIbu ?? this.pekerjaanIbu,
      noHpIbu: noHpIbu ?? this.noHpIbu,
      namaWali: namaWali ?? this.namaWali,
      pekerjaanWali: pekerjaanWali ?? this.pekerjaanWali,
      noHpWali: noHpWali ?? this.noHpWali,
      penghasilanOrtu: penghasilanOrtu ?? this.penghasilanOrtu,
      statusTempatTinggal: statusTempatTinggal ?? this.statusTempatTinggal,
      asalSekolah: asalSekolah ?? this.asalSekolah,
      npsn: npsn ?? this.npsn,
      alamatSekolah: alamatSekolah ?? this.alamatSekolah,
      nilaiRataRata: nilaiRataRata ?? this.nilaiRataRata,
      jurusan1Id: jurusan1Id ?? this.jurusan1Id,
      jurusan2Id: jurusan2Id ?? this.jurusan2Id,
      jalurSeleksi: jalurSeleksi ?? this.jalurSeleksi,
      jarakKm: jarakKm ?? this.jarakKm,
      prestasiLevel: prestasiLevel ?? this.prestasiLevel,
      prestasiPoin: prestasiPoin ?? this.prestasiPoin,
      status: status ?? this.status,
      gelombang: gelombang ?? this.gelombang,
      fotoUrl: fotoUrl ?? this.fotoUrl,
      catatan: catatan ?? this.catatan,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
