/// Daftar jurusan/kompetensi keahlian yang tersedia
class JurusanData {
  JurusanData._();

  static const List<Map<String, dynamic>> daftarJurusan = [
    {
      'kode': 'TJKT',
      'nama': 'Teknik Jaringan Komputer dan Telekomunikasi',
      'deskripsi':
          'Mempelajari instalasi jaringan komputer, administrasi server, '
              'keamanan jaringan, dan sistem telekomunikasi.',
      'icon': 'network',
      'kuotaDefault': 72,
    },
    {
      'kode': 'PPLG',
      'nama': 'Pengembangan Perangkat Lunak dan Gim',
      'deskripsi':
          'Mempelajari pemrograman, pengembangan aplikasi web, mobile, '
              'desktop, dan pembuatan game.',
      'icon': 'code',
      'kuotaDefault': 72,
    },
    {
      'kode': 'DKV',
      'nama': 'Desain Komunikasi Visual',
      'deskripsi': 'Mempelajari desain grafis, fotografi, videografi, animasi, '
          'dan media digital.',
      'icon': 'design',
      'kuotaDefault': 72,
    },
    {
      'kode': 'AKL',
      'nama': 'Akuntansi dan Keuangan Lembaga',
      'deskripsi':
          'Mempelajari pencatatan transaksi keuangan, penyusunan laporan '
              'keuangan, perpajakan, dan audit.',
      'icon': 'accounting',
      'kuotaDefault': 72,
    },
    {
      'kode': 'BDP',
      'nama': 'Bisnis Daring dan Pemasaran',
      'deskripsi':
          'Mempelajari pemasaran online, e-commerce, pengelolaan bisnis '
              'digital, dan strategi pemasaran.',
      'icon': 'business',
      'kuotaDefault': 72,
    },
    {
      'kode': 'TB',
      'nama': 'Tata Boga',
      'deskripsi': 'Mempelajari teknik pengolahan makanan, pastry & bakery, '
          'tata hidang, dan manajemen restoran.',
      'icon': 'food',
      'kuotaDefault': 36,
    },
    {
      'kode': 'PH',
      'nama': 'Perhotelan',
      'deskripsi':
          'Mempelajari manajemen perhotelan, front office, housekeeping, '
              'laundry, dan pelayanan tamu.',
      'icon': 'hotel',
      'kuotaDefault': 36,
    },
    {
      'kode': 'MPLB',
      'nama': 'Manajemen Perkantoran dan Layanan Bisnis',
      'deskripsi':
          'Mempelajari administrasi perkantoran, korespondensi, kearsipan, '
              'dan layanan bisnis.',
      'icon': 'office',
      'kuotaDefault': 72,
    },
  ];
}
