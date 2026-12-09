import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/jurusan.dart';
import 'package:ppdb_smk/core/models/statistik.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';

/// Isi dashboard admin (dibungkus [AdminShell]).
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statistikAsync = ref.watch(dashboardStatistikProvider);
    final harianAsync = ref.watch(statistikHarianProvider(7));
    final jurusanAsync = ref.watch(jurusanListProvider);
    final seleksiAsync = ref.watch(seleksiSummaryProvider);
    final recentAsync = ref.watch(recentPendaftarProvider);
    final tahunAjaran =
        ref.watch(pengaturanProvider).valueOrNull?['tahun_ajaran_aktif'] ??
            AppConstants.defaultTahunAjaran;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(dashboardStatistikProvider);
        ref.invalidate(statistikHarianProvider(7));
        ref.invalidate(jurusanListProvider);
        ref.invalidate(seleksiSummaryProvider);
        ref.invalidate(recentPendaftarProvider);
        await ref.read(dashboardStatistikProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _buildHeader(context, statistikAsync, tahunAjaran),
          _buildHarianCard(context, harianAsync),
          _buildRecent(context, recentAsync.valueOrNull),
          if (statistikAsync.hasError)
            _errorBox(
              'Gagal memuat statistik: ${statistikAsync.error}',
              () => ref.invalidate(dashboardStatistikProvider),
            ),
          _buildStatGrid(context, statistikAsync.valueOrNull),
          _buildKuotaSection(context, jurusanAsync.valueOrNull),
          _buildSeleksiCard(context, seleksiAsync.valueOrNull),
          _buildQuickActions(context),
        ],
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AsyncValue<DashboardStatistik> statistikAsync,
    String tahunAjaran,
  ) {
    final stat = statistikAsync.valueOrNull;
    final format = DateFormat('EEEE, dd MMMM yyyy', 'id_ID');
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.divider),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Buku Besar PPDB', style: AppTheme.display(size: 21)),
          const SizedBox(height: 4),
          Text(
            'Periode $tahunAjaran / ${format.format(DateTime.now())}',
            style:
                const TextStyle(color: AppColors.textSecondary, fontSize: 11),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _headerStat(statistikAsync, stat?.totalPendaftar, 'Pendaftar'),
              _headerStat(statistikAsync, stat?.terverifikasi, 'Terverifikasi'),
              _headerStat(statistikAsync, stat?.diterima, 'Diterima'),
              _headerStat(statistikAsync, stat?.daftarUlang, 'Daftar ulang'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerStat(
    AsyncValue<DashboardStatistik> asyncValue,
    int? value,
    String label,
  ) {
    final displayValue = asyncValue.isLoading
        ? '...'
        : asyncValue.hasError
            ? '!'
            : '${value ?? 0}';
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            displayValue,
            style: const TextStyle(
              color: AppColors.primary,
              fontFamily: AppTheme.displayFont,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 9),
          ),
        ],
      ),
    );
  }

  Widget _buildStatGrid(BuildContext context, DashboardStatistik? stat) {
    final cards = [
      _StatItem(
        'Menunggu Verifikasi',
        '${stat?.menungguVerifikasi ?? 0}',
        Icons.pending_actions,
        AppColors.accent,
        AppRoutes.adminPendaftar,
      ),
      _StatItem(
        'Sedang Verifikasi',
        '${stat?.sedangVerifikasi ?? 0}',
        Icons.fact_check_outlined,
        AppColors.info,
        AppRoutes.adminPendaftar,
      ),
      _StatItem(
        'Cadangan',
        '${stat?.cadangan ?? 0}',
        Icons.hourglass_bottom,
        AppColors.warning,
        AppRoutes.adminSeleksi,
      ),
      _StatItem(
        'Daftar Ulang',
        '${stat?.daftarUlang ?? 0}',
        Icons.how_to_reg,
        AppColors.success,
        AppRoutes.adminDaftarUlang,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: cards.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.7,
        ),
        itemBuilder: (context, index) {
          final item = cards[index];
          return InkWell(
            onTap: () => context.go(item.route),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(item.icon, color: item.color, size: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        item.value,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: item.color,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.label,
                          maxLines: 2,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHarianCard(
    BuildContext context,
    AsyncValue<List<StatistikHarian>> harianAsync,
  ) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pendaftar 7 Hari Terakhir',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            harianAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (error, _) => Text(
                'Grafik tidak tersedia.',
                style: TextStyle(fontSize: 12, color: AppColors.textHint),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const Text(
                    'Belum ada data.',
                    style: TextStyle(fontSize: 12, color: AppColors.textHint),
                  );
                }
                final maxValue =
                    items.map((e) => e.jumlah).reduce((a, b) => a > b ? a : b);
                final maxIndex = items.indexWhere((e) => e.jumlah == maxValue);
                return SizedBox(
                  height: 120,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: items.asMap().entries.map((entry) {
                      final item = entry.value;
                      final ratio =
                          maxValue == 0 ? 0.0 : item.jumlah / maxValue;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                '${item.jumlah}',
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                height: (ratio * 70).clamp(3, 70).toDouble(),
                                decoration: BoxDecoration(
                                  color: entry.key == maxIndex
                                      ? AppColors.accent
                                      : AppColors.limeDark
                                          .withOpacity(0.45 + ratio * 0.55),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat('d/M').format(item.tanggal),
                                style: const TextStyle(
                                  fontSize: 8,
                                  color: AppColors.textHint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKuotaSection(BuildContext context, List<Jurusan>? jurusanList) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Kuota per Jurusan',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                TextButton(
                  onPressed: () => context.go(AppRoutes.adminPengaturan),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: const Size(48, 44),
                  ),
                  child: const Text('Atur', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (jurusanList == null)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              ...jurusanList.map(_buildKuotaBar),
          ],
        ),
      ),
    );
  }

  Widget _buildKuotaBar(Jurusan jurusan) {
    final persen = jurusan.kuota == 0
        ? 0.0
        : (jurusan.terisi / jurusan.kuota).clamp(0.0, 1.0);
    final color = persen > 0.9
        ? AppColors.error
        : persen > 0.7
            ? AppColors.accent
            : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${jurusan.kode} · ${jurusan.nama}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${jurusan.terisi}/${jurusan.kuota}',
                style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: persen,
              minHeight: 6,
              backgroundColor: AppColors.divider,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeleksiCard(BuildContext context, Map<String, int>? summary) {
    final diterima = summary?['diterima'] ?? 0;
    final cadangan = summary?['cadangan'] ?? 0;
    final tidak = summary?['tidakDiterima'] ?? 0;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.go(AppRoutes.adminSeleksi),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.leaderboard,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hasil Seleksi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary == null
                          ? 'Memuat ringkasan...'
                          : 'Diterima $diterima · Cadangan $cadangan · '
                              'Tidak diterima $tidak',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textHint),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      (Icons.people, 'Pendaftar', AppRoutes.adminPendaftar),
      (Icons.leaderboard, 'Seleksi', AppRoutes.adminSeleksi),
      (Icons.campaign, 'Pengumuman', AppRoutes.adminPengumuman),
      (Icons.download, 'Laporan', AppRoutes.adminLaporan),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: actions
            .map(
              (action) => ActionChip(
                avatar: Icon(action.$1, size: 18, color: AppColors.primary),
                label: Text(
                  action.$2,
                  style: const TextStyle(fontSize: 12),
                ),
                onPressed: () => context.go(action.$3),
                backgroundColor: AppColors.primary.withOpacity(0.08),
                side: BorderSide(color: AppColors.primary.withOpacity(0.2)),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildRecent(
    BuildContext context,
    List<Map<String, dynamic>>? rows,
  ) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Antrean Verifikasi',
              style: AppTheme.display(size: 21),
            ),
            const SizedBox(height: 8),
            if (rows == null)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (rows.isEmpty)
              const Text(
                'Belum ada berkas dalam antrean. Pendaftar baru akan muncul di sini.',
                style: TextStyle(fontSize: 12, color: AppColors.textHint),
              )
            else
              ...rows.map((row) {
                final j1 = row['jurusan_1'] as Map<String, dynamic>?;
                final status = StatusPendaftaran.values.firstWhere(
                  (e) => e.name == row['status'],
                  orElse: () => StatusPendaftaran.draft,
                );
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 5),
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.secondaryLight,
                    child: Text(
                      (row['nama_lengkap'] as String? ?? '?')
                          .substring(0, 1)
                          .toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    row['nama_lengkap'] as String? ?? '-',
                    style: const TextStyle(fontSize: 12),
                  ),
                  subtitle: Text(
                    '${j1?['kode'] ?? '-'} · ${status.label}',
                    style: const TextStyle(fontSize: 10),
                  ),
                  trailing:
                      const Icon(Icons.chevron_right, color: AppColors.primary),
                  onTap: () => context.go(
                    '${AppRoutes.adminPendaftar}/${row['id']}',
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _errorBox(String message, VoidCallback onRetry) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 11, color: AppColors.error),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba')),
        ],
      ),
    );
  }
}

class _StatItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String route;

  const _StatItem(this.label, this.value, this.icon, this.color, this.route);
}
