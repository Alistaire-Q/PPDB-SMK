/// Model pengumuman PPDB.
class Pengumuman {
  final String? id;
  final String judul;
  final String konten;
  final String tipe;
  final String? periodeId;
  final String status;
  final DateTime? publishedAt;
  final DateTime? createdAt;

  const Pengumuman({
    this.id,
    required this.judul,
    required this.konten,
    this.tipe = 'umum',
    this.periodeId,
    this.status = 'draft',
    this.publishedAt,
    this.createdAt,
  });

  bool get isPublished => status == 'dipublikasikan';

  factory Pengumuman.fromJson(Map<String, dynamic> json) {
    return Pengumuman(
      id: json['id'] as String?,
      judul: json['judul'] as String,
      konten: json['konten'] as String,
      tipe: json['tipe'] as String? ?? 'umum',
      periodeId: json['periode_id'] as String?,
      status: json['status'] as String? ?? 'draft',
      publishedAt: json['published_at'] != null
          ? DateTime.parse(json['published_at'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'judul': judul,
      'konten': konten,
      'tipe': tipe,
      'periode_id': periodeId,
      'status': status,
      if (publishedAt != null) 'published_at': publishedAt!.toIso8601String(),
    };
  }
}
