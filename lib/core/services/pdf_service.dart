import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/models/jurusan.dart';
import 'package:ppdb_smk/core/models/pendaftar.dart';
import 'package:ppdb_smk/core/models/statistik.dart';

/// Pembuatan dokumen PDF: kartu pendaftaran, surat diterima, laporan.
class PdfService {
  static final _dateFormat = DateFormat('dd MMMM yyyy', 'id_ID');

  // Palet dokumen mengikuti identitas sekolah (Konsep Kartu & Tinta).
  static const _ink = PdfColor.fromInt(0xFF1E4630);
  static const _inkDark = PdfColor.fromInt(0xFF143224);
  static const _cream = PdfColor.fromInt(0xFFF1ECD9);
  static const _border = PdfColor.fromInt(0xFFE0D4C6);
  static const _amber = PdfColor.fromInt(0xFFC98A3D);

  static Future<Uint8List> kartuPendaftaran({
    required Pendaftar pendaftar,
    required Jurusan? jurusan1,
    required Jurusan? jurusan2,
    String? statusSeleksi,
    String tahunAjaran = AppConstants.defaultTahunAjaran,
  }) async {
    final doc = pw.Document();
    final no = pendaftar.noPendaftaran ?? '-';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          _header('KARTU PENDAFTARAN', 'PPDB SMK TAHUN AJARAN $tahunAjaran'),
          pw.SizedBox(height: 20),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _dataRow('No. Pendaftaran', no, bold: true),
                    _dataRow('Nama Lengkap', pendaftar.namaLengkap),
                    _dataRow('NISN', pendaftar.nisn),
                    _dataRow('NIK', pendaftar.nik),
                    _dataRow(
                      'Tempat / Tanggal Lahir',
                      '${pendaftar.tempatLahir}, '
                          '${_dateFormat.format(pendaftar.tanggalLahir)}',
                    ),
                    _dataRow('Jenis Kelamin', pendaftar.jenisKelamin),
                    _dataRow('No. HP', pendaftar.noHp),
                    _dataRow('Email', pendaftar.email),
                    _dataRow('Alamat', pendaftar.alamat),
                  ],
                ),
              ),
              pw.SizedBox(width: 20),
              pw.Column(
                children: [
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: no,
                    width: 96,
                    height: 96,
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(no, style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Divider(),
          pw.SizedBox(height: 8),
          pw.Text(
            'PILIHAN JURUSAN',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 11,
              color: _ink,
            ),
          ),
          pw.SizedBox(height: 8),
          _dataRow('Pilihan 1', _jurusanLabel(jurusan1)),
          _dataRow('Pilihan 2', _jurusanLabel(jurusan2)),
          _dataRow('Jalur Seleksi', pendaftar.jalurSeleksi.label),
          if (pendaftar.jarakKm != null)
            _dataRow('Jarak Domisili', '${pendaftar.jarakKm} km'),
          _dataRow(
            'Status Pendaftaran',
            statusSeleksi ?? pendaftar.status.label,
            bold: true,
          ),
          pw.SizedBox(height: 24),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: _cream,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: _border),
            ),
            child: pw.Text(
              'Kartu ini merupakan bukti pendaftaran yang sah. Simpan dan '
              'tunjukkan kartu ini saat verifikasi berkas di sekolah. '
              'Data yang tercantum mengikuti data yang diisi pada aplikasi PPDB.',
              style: const pw.TextStyle(fontSize: 9, color: _inkDark),
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  'Dicetak pada ${_dateFormat.format(DateTime.now())}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
                pw.SizedBox(height: 48),
                pw.Text('Panitia PPDB SMK'),
              ],
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static Future<Uint8List> suratDiterima({
    required Pendaftar pendaftar,
    required Jurusan? jurusan,
    required double skor,
    int? peringkat,
    String tahunAjaran = AppConstants.defaultTahunAjaran,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(48),
        build: (context) => [
          _header(
            'SURAT KETERANGAN DITERIMA',
            'PPDB SMK TAHUN AJARAN $tahunAjaran',
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Yang bertanda tangan di bawah ini, Panitia Penerimaan Peserta Didik '
            'Baru (PPDB) SMK, menerangkan bahwa:',
            style: const pw.TextStyle(fontSize: 11, lineSpacing: 3),
          ),
          pw.SizedBox(height: 16),
          _dataRow('Nama Lengkap', pendaftar.namaLengkap),
          _dataRow('NISN', pendaftar.nisn),
          _dataRow('No. Pendaftaran', pendaftar.noPendaftaran ?? '-'),
          _dataRow('Asal Sekolah', pendaftar.asalSekolah),
          _dataRow('Jurusan Diterima', _jurusanLabel(jurusan)),
          if (skor > 0) _dataRow('Skor Akhir', skor.toStringAsFixed(2)),
          if (peringkat != null) _dataRow('Peringkat', '$peringkat'),
          pw.SizedBox(height: 16),
          pw.Text(
            'Dinyatakan DITERIMA sebagai peserta didik baru. Peserta wajib '
            'melakukan daftar ulang sesuai jadwal yang ditetapkan. Apabila '
            'tidak melakukan daftar ulang sampai batas waktu, maka '
            'dinyatakan gugur.',
            style: const pw.TextStyle(fontSize: 11, lineSpacing: 3),
          ),
          pw.SizedBox(height: 32),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text('${_dateFormat.format(DateTime.now())}'),
                pw.Text('Kepala Sekolah,'),
                pw.SizedBox(height: 56),
                pw.Text('____________________________'),
              ],
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static Future<Uint8List> laporanRekap({
    required DashboardStatistik statistik,
    required List<Jurusan> jurusan,
    required List<Map<String, dynamic>> pendaftar,
    String tahunAjaran = AppConstants.defaultTahunAjaran,
  }) async {
    final doc = pw.Document();
    final dateFormat = DateFormat('dd/MM/yyyy');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          _header('LAPORAN REKAPITULASI PPDB', 'TAHUN AJARAN $tahunAjaran'),
          pw.SizedBox(height: 14),
          pw.Row(
            children: [
              _statBox('Total Pendaftar', '${statistik.totalPendaftar}'),
              pw.SizedBox(width: 8),
              _statBox('Terverifikasi', '${statistik.terverifikasi}'),
              pw.SizedBox(width: 8),
              _statBox('Diterima', '${statistik.diterima}'),
              pw.SizedBox(width: 8),
              _statBox('Daftar Ulang', '${statistik.daftarUlang}'),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Rekap Kuota Jurusan',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 12,
              color: _ink,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Kode', 'Jurusan', 'Kuota', 'Terisi', 'Sisa'],
            data: jurusan
                .map((j) => [
                      j.kode,
                      j.nama,
                      '${j.kuota}',
                      '${j.terisi}',
                      '${j.sisaKuota}',
                    ])
                .toList(),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 8,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: _ink),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellAlignment: pw.Alignment.centerLeft,
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Daftar Pendaftar',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 12,
              color: _ink,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const [
              'No. Pendaftaran',
              'Nama',
              'NISN',
              'Jurusan 1',
              'Jurusan 2',
              'Jalur',
              'Nilai',
              'Status',
              'Tanggal',
            ],
            data: pendaftar.map((row) {
              final j1 = row['jurusan_1'] as Map<String, dynamic>?;
              final j2 = row['jurusan_2'] as Map<String, dynamic>?;
              return [
                row['no_pendaftaran'] ?? '-',
                row['nama_lengkap'] ?? '-',
                row['nisn'] ?? '-',
                j1?['kode'] ?? '-',
                j2?['kode'] ?? '-',
                row['jalur_seleksi'] ?? '-',
                row['nilai_rata_rata']?.toString() ?? '-',
                row['status'] ?? '-',
                row['created_at'] != null
                    ? dateFormat.format(DateTime.parse(row['created_at']))
                    : '-',
              ];
            }).toList(),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 7,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: _ink),
            cellStyle: const pw.TextStyle(fontSize: 7),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static String laporanCsv(List<Map<String, dynamic>> pendaftar) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln(
      'No Pendaftaran,Nama,NISN,NIK,Email,No HP,Jenis Kelamin,'
      'Jurusan 1,Jurusan 2,Jalur,Nilai Rata-rata,Status,Tanggal Daftar',
    );

    for (final row in pendaftar) {
      final j1 = row['jurusan_1'] as Map<String, dynamic>?;
      final j2 = row['jurusan_2'] as Map<String, dynamic>?;
      final values = [
        row['no_pendaftaran'],
        row['nama_lengkap'],
        row['nisn'],
        row['nik'],
        row['email'],
        row['no_hp'],
        row['jenis_kelamin'],
        j1?['kode'],
        j2?['kode'] ?? '',
        row['jalur_seleksi'],
        row['nilai_rata_rata'],
        row['status'],
        row['created_at'],
      ];
      buffer.writeln(values.map(_csvCell).join(','));
    }

    return buffer.toString();
  }

  static String _csvCell(dynamic value) {
    final text = value?.toString() ?? '';
    if (text.contains(',') || text.contains('"') || text.contains('\n')) {
      return '"${text.replaceAll('"', '""')}"';
    }
    return text;
  }

  static String _jurusanLabel(Jurusan? jurusan) {
    if (jurusan == null) return '-';
    return '${jurusan.kode} - ${jurusan.nama}';
  }

  static pw.Widget _header(String title, String subtitle) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
            bottom: pw.BorderSide(color: _ink, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                title,
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: _inkDark,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                subtitle,
                style: const pw.TextStyle(fontSize: 10, color: _amber),
              ),
            ],
          ),
          pw.Container(
            width: 42,
            height: 42,
            decoration: const pw.BoxDecoration(
              color: _ink,
              shape: pw.BoxShape.circle,
            ),
            alignment: pw.Alignment.center,
            child: pw.Text(
              'SMK',
              style: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _dataRow(String label, String value, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 120,
            child: pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ),
          pw.Text(': ', style: const pw.TextStyle(fontSize: 10)),
          pw.Expanded(
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _statBox(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: _cream,
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(color: _border),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(value,
                style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink)),
            pw.Text(label, style: const pw.TextStyle(fontSize: 8)),
          ],
        ),
      ),
    );
  }
}
