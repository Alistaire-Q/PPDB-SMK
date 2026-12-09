import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/jurusan.dart';
import 'package:ppdb_smk/core/models/pendaftar.dart';
import 'package:ppdb_smk/core/models/pengumuman.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/jurusan_service.dart';
import 'package:ppdb_smk/core/services/pdf_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';
import 'package:ppdb_smk/shared/widgets/ink_paper.dart';
import 'package:printing/printing.dart';

class PengumumanScreen extends ConsumerWidget {
  const PengumumanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendaftarAsync = ref.watch(currentPendaftarProvider);
    final hasilAsync = ref.watch(hasilSayaProvider);
    final pengumumanAsync = ref.watch(pengumumanListProvider);
    final periods = ref.watch(allPeriodeProvider).valueOrNull ?? [];
    final pendaftar = pendaftarAsync.valueOrNull;
    String? tahunAjaran;
    for (final period in periods) {
      if (period.id == pendaftar?.periodeId) {
        tahunAjaran = period.tahunAjaran;
        break;
      }
    }
    tahunAjaran ??= AppConstants.defaultTahunAjaran;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Surat Keterangan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang hasil',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(currentPendaftarProvider);
              ref.invalidate(hasilSayaProvider);
              ref.invalidate(pengumumanListProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(currentPendaftarProvider);
          ref.invalidate(hasilSayaProvider);
          ref.invalidate(pengumumanListProvider);
          await ref.read(pengumumanListProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            if (pendaftarAsync.isLoading || hasilAsync.isLoading)
              const LoadingMessage(message: 'Memuat surat hasil seleksi...')
            else if (pendaftarAsync.hasError || hasilAsync.hasError)
              PaperCard(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    const Icon(Icons.cloud_off_outlined,
                        color: AppColors.error),
                    const SizedBox(height: 10),
                    const Text(
                        'Hasil seleksi belum dapat dimuat. Periksa koneksi lalu coba lagi.'),
                    TextButton(
                      onPressed: () {
                        ref.invalidate(currentPendaftarProvider);
                        ref.invalidate(hasilSayaProvider);
                      },
                      child: const Text('Muat Ulang Hasil'),
                    ),
                  ],
                ),
              )
            else if (pendaftar == null)
              EmptyState(
                icon: Icons.campaign_outlined,
                title: 'Belum Ada Pendaftaran',
                subtitle:
                    'Hasil seleksi dapat dilihat setelah Anda mengisi pendaftaran.',
                actionLabel: 'Isi Formulir Pendaftaran',
                onAction: () => context.go(AppRoutes.pendaftaran),
              )
            else if (hasilAsync.valueOrNull == null)
              const _PendingLetter()
            else
              _ResultLetter(
                pendaftar: pendaftar,
                hasil: hasilAsync.valueOrNull!,
                tahunAjaran: tahunAjaran,
                onDownload: () => _unduhSurat(
                    context, pendaftar, hasilAsync.valueOrNull!, tahunAjaran!),
              ),
            if (pengumumanAsync.valueOrNull?.isNotEmpty == true) ...[
              const DocumentTitle('Pengumuman Panitia'),
              ...(pengumumanAsync.valueOrNull ?? <Pengumuman>[]).map(
                (item) => PaperCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.judul, style: AppTheme.display(size: 17)),
                      const SizedBox(height: 8),
                      Text(item.konten,
                          style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              height: 1.55)),
                      if (item.publishedAt != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          DateFormat('dd MMMM yyyy', 'id_ID')
                              .format(item.publishedAt!),
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _unduhSurat(
    BuildContext context,
    Pendaftar pendaftar,
    Map<String, dynamic> hasil,
    String tahunAjaran,
  ) async {
    try {
      final jurusanId = hasil['jurusan_diterima_id'] as String?;
      Jurusan? jurusan;
      if (jurusanId != null) jurusan = await JurusanService.getById(jurusanId);
      final bytes = await PdfService.suratDiterima(
        pendaftar: pendaftar,
        jurusan: jurusan,
        skor: (hasil['skor_akhir'] as num?)?.toDouble() ?? 0,
        peringkat: (hasil['peringkat'] as num?)?.toInt(),
        tahunAjaran: tahunAjaran,
      );
      await Printing.sharePdf(
        bytes: bytes,
        filename:
            'surat_diterima_${pendaftar.noPendaftaran ?? pendaftar.nisn}.pdf',
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Surat belum dapat dibuat. Periksa koneksi lalu coba lagi.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}

class _PendingLetter extends StatelessWidget {
  const _PendingLetter();

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const Icon(Icons.schedule, size: 48, color: AppColors.accentDark),
          const SizedBox(height: 16),
          Text('Surat Belum Diterbitkan',
              style: AppTheme.display(size: 22), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          const Text(
            'Hasil akan tampil setelah panitia mempublikasikan pengumuman. Gunakan tombol muat ulang untuk memeriksa pembaruan.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, height: 1.6),
          ),
        ],
      ),
    );
  }
}

class _ResultLetter extends StatelessWidget {
  const _ResultLetter({
    required this.pendaftar,
    required this.hasil,
    required this.tahunAjaran,
    required this.onDownload,
  });

  final Pendaftar pendaftar;
  final Map<String, dynamic> hasil;
  final String tahunAjaran;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final status = hasil['status_diterima'] as String? ?? 'cadangan';
    final accepted = status == 'diterima';
    final reserve = status == 'cadangan';
    final jurusan = hasil['jurusan'] as Map<String, dynamic>?;
    final skor = (hasil['skor_akhir'] as num?)?.toDouble() ?? 0;
    final peringkat = (hasil['peringkat'] as num?)?.toInt();
    final title = accepted
        ? 'DITERIMA'
        : reserve
            ? 'CADANGAN'
            : 'BELUM DITERIMA';
    final resultColor = accepted
        ? AppColors.primary
        : reserve
            ? AppColors.accentDark
            : AppColors.error;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.primary),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Image.asset(
                    AppConstants.schoolLogo,
                    width: 66,
                    height: 54,
                    fit: BoxFit.contain,
                    semanticLabel: 'Logo SMK Nusantara 1',
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppConstants.schoolName.toUpperCase(),
                            style: AppTheme.display(size: 18)),
                        const Text('Panitia Penerimaan Peserta Didik Baru',
                            style: TextStyle(
                                fontSize: 10, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(color: AppColors.primary, thickness: 2),
              const SizedBox(height: 10),
              Text('SURAT KETERANGAN', style: AppTheme.display(size: 21)),
              const SizedBox(height: 4),
              Text(
                'Hasil Seleksi PPDB $tahunAjaran',
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 11),
              ),
              const SizedBox(height: 20),
              const Text(
                'Berdasarkan hasil seleksi penerimaan peserta didik baru, panitia menyatakan:',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppColors.textSecondary, fontSize: 12, height: 1.55),
              ),
              const SizedBox(height: 16),
              _LetterRow(label: 'Nama peserta', value: pendaftar.namaLengkap),
              _LetterRow(
                  label: 'No. pendaftaran',
                  value: pendaftar.noPendaftaran ?? '-'),
              _LetterRow(label: 'Skor akhir', value: skor.toStringAsFixed(2)),
              if (peringkat != null)
                _LetterRow(label: 'Peringkat', value: '$peringkat'),
              if (jurusan != null)
                _LetterRow(
                    label: 'Jurusan',
                    value: '${jurusan['kode']} / ${jurusan['nama']}'),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: resultColor, width: 2),
                    ),
                    child: Text(
                      title,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: resultColor),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (accepted)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onDownload,
              icon: const Icon(Icons.download),
              label: const Text('Unduh Surat Keterangan (PDF)'),
            ),
          ),
        if ((accepted || reserve) &&
            pendaftar.status != StatusPendaftaran.resmiDiterima) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentDark),
              onPressed: () => context.push(AppRoutes.daftarUlang),
              icon: const Icon(Icons.how_to_reg),
              label: Text(reserve
                  ? 'Konfirmasi Kesediaan Cadangan'
                  : 'Lanjutkan Daftar Ulang'),
            ),
          ),
        ],
        if (pendaftar.status == StatusPendaftaran.resmiDiterima) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.08),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: AppColors.success.withOpacity(0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.verified, color: AppColors.success),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Daftar ulang telah dikonfirmasi. Anda resmi menjadi '
                    'peserta didik baru SMK Nusantara 1.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _LetterRow extends StatelessWidget {
  const _LetterRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
              width: 112,
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textSecondary))),
          const Text(': '),
          Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
