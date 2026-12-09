import 'package:ppdb_smk/core/constants/app_constants.dart';

/// Satu baris riwayat perubahan status pendaftar.
class StatusHistory {
  final int id;
  final String pendaftarId;
  final StatusPendaftaran status;
  final String? catatan;
  final String? changedBy;
  final DateTime? createdAt;

  const StatusHistory({
    required this.id,
    required this.pendaftarId,
    required this.status,
    this.catatan,
    this.changedBy,
    this.createdAt,
  });

  factory StatusHistory.fromJson(Map<String, dynamic> json) {
    return StatusHistory(
      id: (json['id'] as num?)?.toInt() ?? 0,
      pendaftarId: json['pendaftar_id'] as String,
      status: StatusPendaftaran.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => StatusPendaftaran.draft,
      ),
      catatan: json['catatan'] as String?,
      changedBy: json['changed_by'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }
}
