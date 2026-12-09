/// Model data hasil seleksi
class HasilSeleksi {
  final String? id;
  final String pendaftarId;
  final double skorAkhir;
  final double skorZonasi;
  final double skorPrestasi;
  final double skorAfirmasi;
  final int? peringkat;
  final String statusDiterima; // 'diterima', 'tidak_diterima', 'cadangan'
  final String? jurusanDiterimaId;
  final String? keterangan;
  final DateTime? diumumkanAt;
  final DateTime? createdAt;

  const HasilSeleksi({
    this.id,
    required this.pendaftarId,
    required this.skorAkhir,
    this.skorZonasi = 0,
    this.skorPrestasi = 0,
    this.skorAfirmasi = 0,
    this.peringkat,
    required this.statusDiterima,
    this.jurusanDiterimaId,
    this.keterangan,
    this.diumumkanAt,
    this.createdAt,
  });

  bool get isDiterima => statusDiterima == 'diterima';
  bool get isCadangan => statusDiterima == 'cadangan';

  factory HasilSeleksi.fromJson(Map<String, dynamic> json) {
    return HasilSeleksi(
      id: json['id'] as String?,
      pendaftarId: json['pendaftar_id'] as String,
      skorAkhir: (json['skor_akhir'] as num?)?.toDouble() ?? 0,
      skorZonasi: (json['skor_zonasi'] as num?)?.toDouble() ?? 0,
      skorPrestasi: (json['skor_prestasi'] as num?)?.toDouble() ?? 0,
      skorAfirmasi: (json['skor_afirmasi'] as num?)?.toDouble() ?? 0,
      peringkat: (json['peringkat'] as num?)?.toInt(),
      statusDiterima: json['status_diterima'] as String,
      jurusanDiterimaId: json['jurusan_diterima_id'] as String?,
      keterangan: json['keterangan'] as String?,
      diumumkanAt: json['diumumkan_at'] != null
          ? DateTime.parse(json['diumumkan_at'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'pendaftar_id': pendaftarId,
      'skor_akhir': skorAkhir,
      'skor_zonasi': skorZonasi,
      'skor_prestasi': skorPrestasi,
      'skor_afirmasi': skorAfirmasi,
      'peringkat': peringkat,
      'status_diterima': statusDiterima,
      'jurusan_diterima_id': jurusanDiterimaId,
      'keterangan': keterangan,
    };
  }
}
