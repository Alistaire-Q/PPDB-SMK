import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/laporan_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// Ringkasan dan ekspor laporan PPDB (PDF/CSV).
class AdminLaporanScreen extends ConsumerStatefulWidget {
  const AdminLaporanScreen({super.key});

  @override
  ConsumerState<AdminLaporanScreen> createState() => _AdminLaporanScreenState();
}

class _AdminLaporanScreenState extends ConsumerState<AdminLaporanScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final statistikAsync = ref.watch(dashboardStatistikProvider);
    final jurusanAsync = ref.watch(jurusanListProvider);
    final tahunAjaran =
        ref.watch(pengaturanProvider).valueOrNull?['tahun_ajaran_aktif'] ??
            AppConstants.defaultTahunAjaran;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Laporan PPDB $tahunAjaran',
                style: AppTheme.display(size: 19, color: Colors.white),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ekspor data pendaftar, kuota, dan rekap seleksi untuk '
                'arsip sekolah.',
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _stat(
                    '${statistikAsync.valueOrNull?.totalPendaftar ?? 0}',
                    'Pendaftar',
                  ),
                  _stat(
                    '${statistikAsync.valueOrNull?.terverifikasi ?? 0}',
                    'Terverifikasi',
                  ),
                  _stat(
                    '${statistikAsync.valueOrNull?.diterima ?? 0}',
                    'Diterima',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ekspor Data', style: AppTheme.display(size: 16)),
                const SizedBox(height: 4),
                Text(
                  'Seluruh data pendaftar yang dapat diakses akun akan diekspor.',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _busy ? null : () => _exportPdf(tahunAjaran),
                        icon: _busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.picture_as_pdf, size: 18),
                        label: const Text('PDF'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => _exportCsv(tahunAjaran),
                        icon: const Icon(Icons.table_chart_outlined, size: 18),
                        label: const Text('CSV'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Rekap Kuota', style: AppTheme.display(size: 16)),
                const SizedBox(height: 10),
                jurusanAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (error, _) => EmptyState(
                    icon: Icons.wifi_off,
                    title: 'Gagal memuat kuota',
                    subtitle: error.toString(),
                    actionLabel: 'Coba Lagi',
                    onAction: () => ref.invalidate(jurusanListProvider),
                  ),
                  data: (items) => Column(
                    children: [
                      for (final j in items)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 44,
                                child: Text(
                                  j.kode,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  j.nama,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                              Text(
                                '${j.terisi}/${j.kuota}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: j.kuotaPenuh
                                      ? AppColors.error
                                      : AppColors.success,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Catatan Ekspor', style: AppTheme.display(size: 16)),
                const SizedBox(height: 6),
                const Text(
                  '• PDF berisi rekap statistik, kuota, dan daftar pendaftar.\n'
                  '• CSV dapat dibuka di Excel/Google Sheets (UTF-8).\n'
                  '• Data mengikuti hak akses akun yang sedang login.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Future<void> _exportPdf(String tahunAjaran) async {
    setState(() => _busy = true);
    try {
      final rows = await LaporanService.fetchPendaftar();
      final bytes = await LaporanService.exportPdf(
        rows: rows,
        tahunAjaran: tahunAjaran,
      );
      final yearForFile = tahunAjaran.replaceAll('/', '_');
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'laporan_ppdb_$yearForFile.pdf',
      );
    } catch (error) {
      if (mounted) _snack('Gagal membuat PDF: $error', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportCsv(String tahunAjaran) async {
    setState(() => _busy = true);
    try {
      final rows = await LaporanService.fetchPendaftar();
      final csv = await LaporanService.exportCsv(rows: rows);
      final yearForFile = tahunAjaran.replaceAll('/', '_');
      await Share.shareXFiles(
        [
          XFile.fromData(
            Uint8List.fromList(utf8.encode(csv)),
            name: 'laporan_ppdb_$yearForFile.csv',
            mimeType: 'text/csv',
          ),
        ],
        subject: 'Laporan PPDB $tahunAjaran',
      );
    } catch (error) {
      if (mounted) _snack('Gagal membuat CSV: $error', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }
}
