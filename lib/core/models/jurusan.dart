/// Model data jurusan/kompetensi keahlian
class Jurusan {
  final String? id;
  final String kode;
  final String nama;
  final String? deskripsi;
  final int kuota;
  final int terisi;
  final int peminat;
  final int urutan;
  final bool aktif;
  final DateTime? createdAt;

  const Jurusan({
    this.id,
    required this.kode,
    required this.nama,
    this.deskripsi,
    required this.kuota,
    this.terisi = 0,
    this.peminat = 0,
    this.urutan = 0,
    this.aktif = true,
    this.createdAt,
  });

  int get sisaKuota => kuota - terisi;
  bool get kuotaPenuh => terisi >= kuota;
  double get persentaseTerisi =>
      kuota > 0 ? (terisi / kuota * 100).clamp(0, 100) : 0;

  factory Jurusan.fromJson(Map<String, dynamic> json) {
    return Jurusan(
      id: json['id'] as String?,
      kode: json['kode'] as String,
      nama: json['nama'] as String,
      deskripsi: json['deskripsi'] as String?,
      kuota: (json['kuota'] as num?)?.toInt() ?? 0,
      terisi: (json['terisi'] as num?)?.toInt() ?? 0,
      peminat: (json['peminat'] as num?)?.toInt() ?? 0,
      urutan: (json['urutan'] as num?)?.toInt() ?? 0,
      aktif: json['aktif'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'kode': kode,
      'nama': nama,
      'deskripsi': deskripsi,
      'kuota': kuota,
      'terisi': terisi,
      'peminat': peminat,
      'urutan': urutan,
      'aktif': aktif,
    };
  }
}
