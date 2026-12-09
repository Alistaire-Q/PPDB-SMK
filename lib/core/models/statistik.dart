/// Ringkasan statistik dashboard admin.
class DashboardStatistik {
  final int totalPendaftar;
  final int menungguVerifikasi;
  final int sedangVerifikasi;
  final int terverifikasi;
  final int diterima;
  final int tidakDiterima;
  final int cadangan;
  final int daftarUlang;
  final int totalJurusan;
  final int totalKuota;

  const DashboardStatistik({
    this.totalPendaftar = 0,
    this.menungguVerifikasi = 0,
    this.sedangVerifikasi = 0,
    this.terverifikasi = 0,
    this.diterima = 0,
    this.tidakDiterima = 0,
    this.cadangan = 0,
    this.daftarUlang = 0,
    this.totalJurusan = 0,
    this.totalKuota = 0,
  });

  int get sisaKuota => (totalKuota - diterima).clamp(0, totalKuota);

  double get persentaseTerisi =>
      totalKuota == 0 ? 0 : (diterima / totalKuota * 100).clamp(0, 100);

  factory DashboardStatistik.fromJson(Map<String, dynamic> json) {
    int val(String key) => (json[key] as num?)?.toInt() ?? 0;
    return DashboardStatistik(
      totalPendaftar: val('total_pendaftar'),
      menungguVerifikasi: val('menunggu_verifikasi'),
      sedangVerifikasi: val('sedang_verifikasi'),
      terverifikasi: val('terverifikasi'),
      diterima: val('diterima'),
      tidakDiterima: val('tidak_diterima'),
      cadangan: val('cadangan'),
      daftarUlang: val('daftar_ulang'),
      totalJurusan: val('total_jurusan'),
      totalKuota: val('total_kuota'),
    );
  }

  static const empty = DashboardStatistik();
}

/// Titik data grafik pendaftar harian.
class StatistikHarian {
  final DateTime tanggal;
  final int jumlah;

  const StatistikHarian({required this.tanggal, required this.jumlah});

  factory StatistikHarian.fromJson(Map<String, dynamic> json) {
    return StatistikHarian(
      tanggal: DateTime.parse(json['tanggal'] as String),
      jumlah: (json['jumlah'] as num?)?.toInt() ?? 0,
    );
  }
}
