import 'dart:typed_data';

import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/models/statistik.dart';
import 'package:ppdb_smk/core/services/dashboard_service.dart';
import 'package:ppdb_smk/core/services/jurusan_service.dart';
import 'package:ppdb_smk/core/services/pdf_service.dart';
import 'package:ppdb_smk/core/services/pendaftaran_service.dart';

/// Pengambilan data dan pembuatan berkas laporan.
class LaporanService {
  static Future<List<Map<String, dynamic>>> fetchPendaftar({
    String? search,
  }) async {
    const pageSize = 500;
    final rows = <Map<String, dynamic>>[];
    var offset = 0;

    while (true) {
      final page = await PendaftaranService.listForAdmin(
        search: search,
        limit: pageSize,
        offset: offset,
      );
      rows.addAll(page);
      if (page.length < pageSize) return rows;
      offset += page.length;
    }
  }

  static Future<Uint8List> exportPdf({
    List<Map<String, dynamic>>? rows,
    String? tahunAjaran,
  }) async {
    final statistik = await DashboardService.getStatistik();
    final jurusan = await JurusanService.getAll();
    final pendaftar = rows ?? await fetchPendaftar();
    return PdfService.laporanRekap(
      statistik: statistik,
      jurusan: jurusan,
      pendaftar: pendaftar,
      tahunAjaran: tahunAjaran ?? AppConstants.defaultTahunAjaran,
    );
  }

  static Future<String> exportCsv({List<Map<String, dynamic>>? rows}) async {
    final pendaftar = rows ?? await fetchPendaftar();
    return PdfService.laporanCsv(pendaftar);
  }

  static Future<DashboardStatistik> statistik() =>
      DashboardService.getStatistik();
}
