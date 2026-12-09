/// Model data periode PPDB
class PeriodePpdb {
  final String? id;
  final String tahunAjaran;
  final DateTime tanggalBuka;
  final DateTime tanggalTutup;
  final int gelombang;
  final bool aktif;
  final String? keterangan;
  final DateTime? createdAt;

  const PeriodePpdb({
    this.id,
    required this.tahunAjaran,
    required this.tanggalBuka,
    required this.tanggalTutup,
    required this.gelombang,
    this.aktif = true,
    this.keterangan,
    this.createdAt,
  });

  bool get sedangBerlangsung {
    final now = DateTime.now();
    return aktif && now.isAfter(tanggalBuka) && now.isBefore(tanggalTutup);
  }

  bool get sudahBerakhir => DateTime.now().isAfter(tanggalTutup);
  bool get belumDibuka => DateTime.now().isBefore(tanggalBuka);

  factory PeriodePpdb.fromJson(Map<String, dynamic> json) {
    return PeriodePpdb(
      id: json['id'] as String?,
      tahunAjaran: json['tahun_ajaran'] as String,
      tanggalBuka: DateTime.parse(json['tanggal_buka'] as String),
      tanggalTutup: DateTime.parse(json['tanggal_tutup'] as String),
      gelombang: json['gelombang'] as int,
      aktif: json['aktif'] as bool? ?? true,
      keterangan: json['keterangan'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'tahun_ajaran': tahunAjaran,
      'tanggal_buka': tanggalBuka.toIso8601String(),
      'tanggal_tutup': tanggalTutup.toIso8601String(),
      'gelombang': gelombang,
      'aktif': aktif,
      'keterangan': keterangan,
    };
  }
}
