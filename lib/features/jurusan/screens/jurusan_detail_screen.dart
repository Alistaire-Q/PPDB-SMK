import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/jurusan.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';

/// Detail jurusan beserta kuota dan peminat.
class JurusanDetailScreen extends ConsumerWidget {
  const JurusanDetailScreen({super.key, required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jurusanAsync = ref.watch(jurusanByKodeProvider(kode));

    return Scaffold(
      appBar: AppBar(title: Text(kode)),
      body: jurusanAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'Gagal memuat jurusan',
          subtitle: error.toString(),
          actionLabel: 'Coba Lagi',
          onAction: () => ref.invalidate(jurusanByKodeProvider(kode)),
        ),
        data: (jurusan) {
          if (jurusan == null) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'Jurusan tidak ditemukan',
              subtitle: 'Jurusan mungkin sudah tidak aktif.',
            );
          }
          return _buildDetail(context, jurusan);
        },
      ),
    );
  }

  Widget _buildDetail(BuildContext context, Jurusan jurusan) {
    const iconMap = {
      'TJKT': Icons.router,
      'PPLG': Icons.code,
      'DKV': Icons.palette,
      'AKL': Icons.account_balance,
      'BDP': Icons.trending_up,
      'TB': Icons.restaurant,
      'PH': Icons.hotel,
      'MPLB': Icons.business_center,
    };
    final persen = jurusan.kuota == 0
        ? 0.0
        : (jurusan.peminat / jurusan.kuota).clamp(0.0, 1.0);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    iconMap[jurusan.kode] ?? Icons.school,
                    size: 34,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        jurusan.kode,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        jurusan.nama,
                        style: AppTheme.display(
                          size: 18,
                          color: Colors.white,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _statBox('Kuota', '${jurusan.kuota}', AppColors.primary),
              const SizedBox(width: 10),
              _statBox('Peminat', '${jurusan.peminat}', AppColors.accent),
              const SizedBox(width: 10),
              _statBox(
                'Sisa',
                '${jurusan.sisaKuota}',
                jurusan.sisaKuota > 0 ? AppColors.success : AppColors.error,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tentang Jurusan',
                      style: AppTheme.display(size: 17)),
                  const SizedBox(height: 8),
                  Text(
                    jurusan.deskripsi ?? 'Deskripsi jurusan belum tersedia.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                  ),
                  const Divider(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Tingkat persaingan',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        jurusan.peminat >= jurusan.kuota
                            ? 'Kuota penuh - ${jurusan.peminat} peminat'
                            : '${(persen * 100).toStringAsFixed(0)}% peminat dari kuota',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: persen > 0.85
                              ? AppColors.accentDark
                              : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: persen,
                      minHeight: 8,
                      backgroundColor: AppColors.divider,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        persen > 0.85 ? AppColors.accent : AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lightbulb_outline,
                          color: AppColors.accent, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Tips Memilih Jurusan',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Pilih jurusan sesuai minat dan bakat. Anda dapat memilih '
                    'jurusan pilihan 2 sebagai cadangan jika pilihan 1 penuh.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => context.go(AppRoutes.pendaftaran),
                      icon: const Icon(Icons.edit_note),
                      label: const Text('Daftar ke Jurusan Ini'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
