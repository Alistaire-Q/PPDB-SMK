import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/jurusan.dart';
import 'package:ppdb_smk/core/models/pendaftar.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/pdf_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';

/// Pratinjau dan unduh kartu pendaftaran (PDF).
class KartuPendaftaranScreen extends ConsumerStatefulWidget {
  const KartuPendaftaranScreen({super.key});

  @override
  ConsumerState<KartuPendaftaranScreen> createState() =>
      _KartuPendaftaranScreenState();
}

class _KartuPendaftaranScreenState
    extends ConsumerState<KartuPendaftaranScreen> {
  Pendaftar? _pendaftar;
  Uint8List? _bytes;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pendaftar = await ref.read(currentPendaftarProvider.future);
      if (pendaftar == null) {
        throw Exception('Data pendaftaran belum tersedia.');
      }
      final jurusanList = await ref.read(jurusanListProvider.future);
      final periods = await ref.read(allPeriodeProvider.future);
      var tahunAjaran = AppConstants.defaultTahunAjaran;
      for (final period in periods) {
        if (period.id == pendaftar.periodeId) {
          tahunAjaran = period.tahunAjaran;
          break;
        }
      }

      Jurusan? find(String? id) {
        if (id == null) return null;
        for (final j in jurusanList) {
          if (j.id == id) return j;
        }
        return null;
      }

      final bytes = await PdfService.kartuPendaftaran(
        pendaftar: pendaftar,
        jurusan1: find(pendaftar.jurusan1Id),
        jurusan2: find(pendaftar.jurusan2Id),
        statusSeleksi: pendaftar.status.label,
        tahunAjaran: tahunAjaran,
      );

      if (!mounted) return;
      setState(() {
        _pendaftar = pendaftar;
        _bytes = bytes;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kartu Pendaftaran'),
        actions: [
          if (_bytes != null)
            IconButton(
              tooltip: 'Bagikan / cetak',
              icon: const Icon(Icons.share),
              onPressed: () {
                Printing.sharePdf(
                  bytes: _bytes!,
                  filename:
                      'kartu_${_pendaftar?.noPendaftaran ?? _pendaftar?.nisn ?? 'ppdb'}.pdf',
                );
              },
            ),
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EmptyState(
                  icon: Icons.error_outline,
                  title: 'Gagal membuat kartu',
                  subtitle: _error,
                  actionLabel: 'Coba Lagi',
                  onAction: _load,
                )
              : Column(
                  children: [
                    if (_pendaftar?.noPendaftaran == null)
                      Container(
                        width: double.infinity,
                        color: AppColors.warning.withOpacity(0.12),
                        padding: const EdgeInsets.all(12),
                        child: const Text(
                          'Nomor pendaftaran belum terbit. Kartu ini masih '
                          'berstatus draft. Submit pendaftaran untuk mendapatkan '
                          'nomor resmi.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    Expanded(
                      child: PdfPreview(
                        build: (format) async => _bytes!,
                        canChangePageFormat: false,
                        canChangeOrientation: false,
                        canDebug: false,
                        allowPrinting: true,
                        allowSharing: true,
                        pdfFileName:
                            'kartu_pendaftaran_${_pendaftar?.nisn ?? ''}.pdf',
                      ),
                    ),
                  ],
                ),
    );
  }
}
