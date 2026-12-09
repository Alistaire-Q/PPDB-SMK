import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/jurusan.dart';
import 'package:ppdb_smk/core/models/pendaftar.dart';
import 'package:ppdb_smk/core/models/periode_ppdb.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';
import 'package:ppdb_smk/shared/widgets/ink_paper.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final pendaftar = ref.watch(currentPendaftarProvider).valueOrNull;
    final jurusanAsync = ref.watch(jurusanListProvider);
    final periode = ref.watch(periodeAktifProvider).valueOrNull;
    final unreadCount = ref.watch(notifikasiUnreadProvider).valueOrNull ?? 0;
    final user = SupabaseService.currentUser;
    final nama = profile?.namaLengkap ??
        user?.userMetadata?['nama_lengkap'] as String? ??
        'Calon Siswa';

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(currentPendaftarProvider);
          ref.invalidate(jurusanListProvider);
          ref.invalidate(periodeAktifProvider);
          await Future.wait([
            ref.read(currentPendaftarProvider.future),
            ref.read(jurusanListProvider.future),
          ]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            _WelcomeHeader(
              name: nama,
              period: periode,
              unreadCount: unreadCount,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: _ParticipantCard(pendaftar: pendaftar),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Row(
                children: [
                  _QuickAction(
                    label: 'Daftar',
                    icon: Icons.edit_note,
                    onTap: () => context.go(AppRoutes.pendaftaran),
                  ),
                  _QuickAction(
                    label: 'Status',
                    icon: Icons.schedule,
                    onTap: () => context.go(AppRoutes.status),
                  ),
                  _QuickAction(
                    label: 'Hasil',
                    icon: Icons.workspace_premium_outlined,
                    onTap: () => context.go(AppRoutes.pengumuman),
                  ),
                  _QuickAction(
                    label: 'Info',
                    icon: Icons.info_outline,
                    onTap: () => _showInfo(context, periode),
                  ),
                ],
              ),
            ),
            const DocumentTitle(
              'Papan Kuota Jurusan',
              subtitle: 'Jumlah pendaftar dan ketersediaan kuota saat ini.',
            ),
            jurusanAsync.when(
              loading: () =>
                  const LoadingMessage(message: 'Memuat kuota jurusan...'),
              error: (_, __) => PaperCard(
                child: Column(
                  children: [
                    const Icon(Icons.cloud_off_outlined,
                        color: AppColors.error),
                    const SizedBox(height: 8),
                    const Text(
                        'Kuota belum dapat dimuat. Periksa koneksi lalu coba lagi.'),
                    TextButton(
                      onPressed: () => ref.invalidate(jurusanListProvider),
                      child: const Text('Muat Ulang Kuota'),
                    ),
                  ],
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const PaperCard(
                    child:
                        Text('Belum ada jurusan yang dibuka pada periode ini.'),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children:
                        items.map((item) => _QuotaCard(jurusan: item)).toList(),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton.icon(
                onPressed: () => _showInfo(context, periode),
                icon: const Icon(Icons.article_outlined),
                label: const Text('Baca Panduan Pendaftaran'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showInfo(BuildContext context, PeriodePpdb? periode) {
    final format = DateFormat('dd MMMM yyyy', 'id_ID');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.paper,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .72,
        builder: (ctx, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
          children: [
            Text(
              'Panduan PPDB ${periode?.tahunAjaran ?? AppConstants.defaultTahunAjaran}',
              style: AppTheme.display(size: 23),
            ),
            const SizedBox(height: 18),
            if (periode != null)
              _InfoRow(
                title: 'Gelombang ${periode.gelombang}',
                description:
                    '${format.format(periode.tanggalBuka)} sampai ${format.format(periode.tanggalTutup)}.',
              ),
            const _InfoRow(
              title: 'Dokumen pendaftaran',
              description:
                  'Ijazah atau SKL, rapor, akta kelahiran, kartu keluarga, KTP orang tua, pas foto, dan dokumen pendukung jalur seleksi.',
            ),
            const _InfoRow(
              title: 'Alur pendaftaran',
              description:
                  'Buat akun, isi formulir, unggah berkas, ikuti verifikasi dan seleksi, lihat pengumuman, lalu daftar ulang.',
            ),
            const _InfoRow(
              title: 'Jalur seleksi',
              description:
                  'Zonasi, prestasi akademik, prestasi non-akademik, afirmasi, dan perpindahan tugas orang tua.',
            ),
            const _InfoRow(
              title: 'Biaya',
              description:
                  'Pendaftaran PPDB tidak dipungut biaya. Waspadai pihak yang meminta pembayaran atas nama panitia.',
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  context.go(AppRoutes.pendaftaran);
                },
                child: const Text('Isi Formulir Pendaftaran'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({
    required this.name,
    required this.period,
    required this.unreadCount,
  });

  final String name;
  final PeriodePpdb? period;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final greeting = now.hour < 11
        ? 'Selamat pagi'
        : now.hour < 15
            ? 'Selamat siang'
            : now.hour < 19
                ? 'Selamat sore'
                : 'Selamat malam';
    final closing = period == null
        ? 'Jadwal pendaftaran akan diumumkan oleh panitia.'
        : 'Pendaftaran ditutup ${DateFormat('dd MMM yyyy', 'id_ID').format(period!.tanggalTutup)}.';

    return Container(
      color: AppColors.paper,
      child: Stack(
        children: [
          const Positioned.fill(child: MeridianLines(color: Color(0x44C98A3D))),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          period == null
                              ? 'PPDB SMK NUSANTARA 1'
                              : 'PPDB ${period!.tahunAjaran} / GELOMBANG ${period!.gelombang}',
                          style: const TextStyle(
                            color: AppColors.accentDark,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (DemoSession.isPreview) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.accentLight,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'MODE DEMO',
                              style: TextStyle(
                                color: AppColors.accentDark,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text('$greeting,', style: AppTheme.display(size: 26)),
                        Text(name, style: AppTheme.display(size: 26)),
                        const SizedBox(height: 8),
                        Text(
                          closing,
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        tooltip: 'Buka notifikasi',
                        onPressed: () => context.push(AppRoutes.notifikasi),
                        icon: const Icon(Icons.notifications_outlined,
                            color: AppColors.primary),
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          right: 3,
                          top: 3,
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: const BoxDecoration(
                                color: AppColors.error, shape: BoxShape.circle),
                            child: Text(
                              unreadCount > 99 ? '99+' : '$unreadCount',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 9),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParticipantCard extends StatelessWidget {
  const _ParticipantCard({required this.pendaftar});
  final Pendaftar? pendaftar;

  @override
  Widget build(BuildContext context) {
    final exists = pendaftar != null;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(7),
        side: const BorderSide(color: AppColors.primary),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(7),
        onTap: () =>
            context.go(exists ? AppRoutes.status : AppRoutes.pendaftaran),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 102, 17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'KARTU PESERTA',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    exists
                        ? pendaftar!.noPendaftaran ?? 'DRAFT PENDAFTARAN'
                        : 'BELUM TERDAFTAR',
                    style: AppTheme.display(size: 20),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    exists
                        ? pendaftar!.jalurSeleksi.label
                        : 'Lengkapi formulir untuk membuat kartu peserta.',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    exists
                        ? pendaftar!.namaLengkap
                        : 'PPDB ${AppConstants.defaultTahunAjaran}',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 10,
              top: 10,
              child: InkStamp(
                size: 82,
                label: !exists
                    ? 'FORMULIR'
                    : switch (pendaftar!.status) {
                        StatusPendaftaran.diterima ||
                        StatusPendaftaran.resmiDiterima =>
                          'DITERIMA',
                        StatusPendaftaran.revisi => 'PERLU REVISI',
                        StatusPendaftaran.draft => 'DRAFT',
                        _ => 'TERKIRIM',
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(
      {required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: const BorderSide(color: AppColors.divider),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 76,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 24, color: AppColors.primary),
                  const SizedBox(height: 4),
                  Text(label,
                      style: const TextStyle(
                          fontSize: 11,
                          height: 1,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuotaCard extends StatelessWidget {
  const _QuotaCard({required this.jurusan});
  final Jurusan jurusan;

  @override
  Widget build(BuildContext context) {
    final ratio = jurusan.kuota == 0
        ? 0.0
        : (jurusan.terisi / jurusan.kuota).clamp(0.0, 1.0);
    final nearlyFull = ratio >= .85;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(7),
          side: const BorderSide(color: AppColors.divider),
        ),
        child: InkWell(
          onTap: () => context.push('/jurusan/${jurusan.kode}'),
          borderRadius: BorderRadius.circular(7),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(jurusan.kode,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        jurusan.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${jurusan.terisi}/${jurusan.kuota}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 6,
                          backgroundColor: AppColors.cream,
                          valueColor: AlwaysStoppedAnimation(nearlyFull
                              ? AppColors.accentDark
                              : AppColors.limeDark),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'sisa ${jurusan.sisaKuota}',
                      style: TextStyle(
                        fontSize: 11,
                        color: nearlyFull
                            ? AppColors.accentDark
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.title, required this.description});
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTheme.display(size: 17)),
          const SizedBox(height: 5),
          Text(description,
              style: const TextStyle(
                  color: AppColors.textSecondary, height: 1.55)),
        ],
      ),
    );
  }
}
