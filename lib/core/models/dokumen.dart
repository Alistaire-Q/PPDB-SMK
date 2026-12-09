import 'package:ppdb_smk/core/constants/app_constants.dart';

/// Model data dokumen yang diupload pendaftar
class Dokumen {
  final String? id;
  final String pendaftarId;
  final JenisDokumen jenisDokumen;
  final String filePath;
  final String? fileName;
  final int? fileSize;
  final StatusVerifikasi statusVerifikasi;
  final String? catatan;
  final DateTime? uploadedAt;
  final DateTime? verifiedAt;

  const Dokumen({
    this.id,
    required this.pendaftarId,
    required this.jenisDokumen,
    required this.filePath,
    this.fileName,
    this.fileSize,
    this.statusVerifikasi = StatusVerifikasi.menunggu,
    this.catatan,
    this.uploadedAt,
    this.verifiedAt,
  });

  factory Dokumen.fromJson(Map<String, dynamic> json) {
    return Dokumen(
      id: json['id'] as String?,
      pendaftarId: json['pendaftar_id'] as String,
      jenisDokumen: JenisDokumen.values.firstWhere(
        (e) => e.name == json['jenis_dokumen'],
        orElse: () => JenisDokumen.foto,
      ),
      filePath: json['file_path'] as String,
      fileName: json['file_name'] as String?,
      fileSize: json['file_size'] as int?,
      statusVerifikasi: StatusVerifikasi.values.firstWhere(
        (e) => e.name == json['status_verifikasi'],
        orElse: () => StatusVerifikasi.menunggu,
      ),
      catatan: json['catatan'] as String?,
      uploadedAt: json['uploaded_at'] != null
          ? DateTime.parse(json['uploaded_at'] as String)
          : null,
      verifiedAt: json['verified_at'] != null
          ? DateTime.parse(json['verified_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'pendaftar_id': pendaftarId,
      'jenis_dokumen': jenisDokumen.name,
      'file_path': filePath,
      'file_name': fileName,
      'file_size': fileSize,
      'status_verifikasi': statusVerifikasi.name,
      'catatan': catatan,
    };
  }
}
