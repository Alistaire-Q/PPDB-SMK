import 'package:ppdb_smk/core/constants/app_constants.dart';

/// Model data daftar ulang peserta yang diterima/cadangan.
class DaftarUlang {
  final String? id;
  final String pendaftarId;
  final bool konfirmasi;
  final DateTime? batasWaktu;
  final DateTime? dikonfirmasiAt;
  final StatusDaftarUlang status;
  final String? buktiPath;
  final String? catatan;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const DaftarUlang({
    this.id,
    required this.pendaftarId,
    this.konfirmasi = false,
    this.batasWaktu,
    this.dikonfirmasiAt,
    this.status = StatusDaftarUlang.menunggu,
    this.buktiPath,
    this.catatan,
    this.createdAt,
    this.updatedAt,
  });

  bool get isDikonfirmasi => status == StatusDaftarUlang.dikonfirmasi;
  bool get isGugur => status == StatusDaftarUlang.gugur;

  bool get isLewatBatas {
    final batas = batasWaktu;
    return batas != null && DateTime.now().isAfter(batas) && !isDikonfirmasi;
  }

  int get sisaHari {
    final batas = batasWaktu;
    if (batas == null) return 0;
    final selisih = batas.difference(DateTime.now()).inDays;
    return selisih < 0 ? 0 : selisih;
  }

  factory DaftarUlang.fromJson(Map<String, dynamic> json) {
    return DaftarUlang(
      id: json['id'] as String?,
      pendaftarId: json['pendaftar_id'] as String,
      konfirmasi: json['konfirmasi'] as bool? ?? false,
      batasWaktu: json['batas_waktu'] != null
          ? DateTime.parse(json['batas_waktu'] as String)
          : null,
      dikonfirmasiAt: json['dikonfirmasi_at'] != null
          ? DateTime.parse(json['dikonfirmasi_at'] as String)
          : null,
      status: StatusDaftarUlang.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => StatusDaftarUlang.menunggu,
      ),
      buktiPath: json['bukti_path'] as String?,
      catatan: json['catatan'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'pendaftar_id': pendaftarId,
      'konfirmasi': konfirmasi,
      if (batasWaktu != null) 'batas_waktu': batasWaktu!.toIso8601String(),
      if (dikonfirmasiAt != null)
        'dikonfirmasi_at': dikonfirmasiAt!.toIso8601String(),
      'status': status.name,
      'bukti_path': buktiPath,
      'catatan': catatan,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }
}
