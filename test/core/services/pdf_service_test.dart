import 'package:flutter_test/flutter_test.dart';
import 'package:ppdb_smk/core/services/pdf_service.dart';

void main() {
  group('PdfService.laporanCsv', () {
    test('quotes cells containing commas, quotes, and line breaks', () {
      final csv = PdfService.laporanCsv([
        {
          'nama_lengkap': 'Siswa, "Contoh"\nKelas 9',
          'jurusan_1': {'kode': 'PPLG'},
        },
      ]);

      expect(csv, contains('"Siswa, ""Contoh""\nKelas 9"'));
      expect(csv, contains('PPLG'));
    });

    test('writes a header even when there are no applicants', () {
      final csv = PdfService.laporanCsv(const []);

      expect(csv, startsWith('\uFEFFNo Pendaftaran,Nama,NISN'));
      expect(csv.split('\n'), hasLength(2));
    });
  });
}
