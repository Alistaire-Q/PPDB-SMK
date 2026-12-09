import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/seleksi_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';
import 'package:ppdb_smk/shared/widgets/status_badge.dart';

/// Halaman proses seleksi: hitung, approval, publikasi, reset.
class AdminSeleksiScreen extends ConsumerStatefulWidget {
  const AdminSeleksiScreen({super.key});

  @override
  ConsumerState<AdminSeleksiScreen> createState() => _AdminSeleksiScreenState();
}

class _AdminSeleksiScreenState extends ConsumerState<AdminSeleksiScreen> {
  String? _filter;
  bool _busy = false;

  static const _filters = <(String, String?)>[
    ('Semua', null),
    ('Diterima', 'diterima'),
    ('Cadangan', 'cadangan'),
    ('Tidak Diterima', 'tidakDiterima'),
  ];

  Future<void> _run(
    String action,
    String confirmTitle,
    String confirmMessage, {
    bool danger = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          danger ? Icons.warning_amber : Icons.help_outline,
          color: danger ? AppColors.error : AppColors.primary,
          size: 40,
        ),
        title: Text(confirmTitle),
        content: Text(confirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: danger ? AppColors.error : AppColors.primary,
            ),
            child: const Text('Ya, Lanjutkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      final result = switch (action) {
        'hitung' => await SeleksiService.hitung(),
        'approve' => await SeleksiService.approve(),
        'publish' => await SeleksiService.publish(),
        _ => await SeleksiService.reset(),
      };

      ref.invalidate(seleksiSummaryProvider);
      ref.invalidate(hasilSeleksiAdminProvider);
      ref.invalidate(pengaturanProvider);
      ref.invalidate(dashboardStatistikProvider);
      ref.invalidate(daftarPendaftarAdminProvider);
      ref.invalidate(daftarUlangAdminProvider);

      if (!mounted) return;
      final message = result['message']?.toString() ?? 'Proses berhasil.';
      final extra =
          result['total'] != null ? ' Total: ${result['total']}.' : '';
      _snack('$message$extra');
    } catch (error) {
      if (mounted) _snack('Gagal: $error', isError: true);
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

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(seleksiSummaryProvider);
    final hasilAsync = ref.watch(hasilSeleksiAdminProvider(_filter));
    final pengaturan = ref.watch(pengaturanProvider).valueOrNull;
    final periodeAktif = ref.watch(periodeAktifProvider).valueOrNull;
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final isAdmin = profile?.role == UserRole.admin;
    final isKepsek = profile?.role == UserRole.kepalaSekolah;
    final disetujui = pengaturan?['hasil_seleksi_disetujui'] == 'true' &&
        pengaturan?['hasil_seleksi_disetujui_periode_id'] == periodeAktif?.id;
    final isPublished = pengaturan?['pengumuman_aktif'] == 'true' &&
        pengaturan?['hasil_seleksi_diumumkan_periode_id'] == periodeAktif?.id;
    final summary = summaryAsync.valueOrNull;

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
                'Proses Seleksi PPDB',
                style: AppTheme.display(size: 18, color: Colors.white),
              ),
              const SizedBox(height: 4),
              const Text(
                'Hitung peringkat, setujui, lalu publikasikan. '
                'Hasil hanya terlihat pendaftar setelah dipublikasikan.',
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _summaryChip('Diterima', '${summary?['diterima'] ?? 0}'),
                  const SizedBox(width: 8),
                  _summaryChip('Cadangan', '${summary?['cadangan'] ?? 0}'),
                  const SizedBox(width: 8),
                  _summaryChip(
                    'Tidak',
                    '${summary?['tidakDiterima'] ?? 0}',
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
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alur Seleksi',
                  style: AppTheme.display(size: 16),
                ),
                const SizedBox(height: 10),
                _stepRow(
                  1,
                  'Hitung Perangkingan',
                  'Skor akademik + bonus jalur, alokasi kuota pilihan 1 & 2.',
                  'Hitung',
                  () => _run(
                    'hitung',
                    'Hitung Perangkingan?',
                    'Sistem akan menghitung skor dan mengalokasikan kuota '
                        'berdasarkan data pendaftar terverifikasi. Data hasil '
                        'sebelumnya akan diganti.',
                  ),
                  enabled: !_busy && isAdmin && !disetujui,
                ),
                _stepRow(
                  2,
                  'Persetujuan Kepala Sekolah',
                  isKepsek
                      ? 'Anda dapat menyetujui hasil perangkingan.'
                      : 'Menunggu persetujuan Kepala Sekolah.',
                  disetujui ? 'Disetujui' : 'Setujui',
                  () => _run(
                    'approve',
                    'Setujui Hasil Seleksi?',
                    'Hasil perangkingan akan ditandai disetujui dan siap '
                        'dipublikasikan oleh admin.',
                  ),
                  enabled: !_busy && !disetujui && isKepsek,
                  done: disetujui,
                ),
                _stepRow(
                  3,
                  'Publikasikan Hasil',
                  isPublished
                      ? 'Hasil seleksi sudah diumumkan.'
                      : disetujui
                          ? 'Hasil siap diumumkan ke seluruh pendaftar.'
                          : 'Butuh persetujuan Kepala Sekolah terlebih dahulu.',
                  isPublished ? 'Dipublikasikan' : 'Publikasikan',
                  () => _run(
                    'publish',
                    'Publikasikan Hasil?',
                    'Setelah dipublikasikan, seluruh pendaftar dapat melihat '
                        'hasil seleksi dan daftar ulang otomatis dibuat. '
                        'Tindakan ini memengaruhi data secara permanen.',
                  ),
                  enabled: !_busy && isAdmin && disetujui && !isPublished,
                  done: isPublished,
                ),
                const Divider(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _busy || !isAdmin
                        ? null
                        : () => _run(
                              'reset',
                              'Reset Hasil Seleksi?',
                              'Seluruh hasil seleksi dan data daftar ulang akan '
                                  'dihapus, status pendaftar dikembalikan ke '
                                  'terverifikasi. Tindakan ini tidak dapat '
                                  'dibatalkan.',
                              danger: true,
                            ),
                    icon: const Icon(Icons.restart_alt, size: 18),
                    label: const Text('Reset Hasil Seleksi'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Daftar Hasil', style: AppTheme.display(size: 16)),
        const SizedBox(height: 8),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final filter = _filters[index];
              return ChoiceChip(
                label: Text(filter.$1, style: const TextStyle(fontSize: 11)),
                selected: _filter == filter.$2,
                onSelected: (_) => setState(() => _filter = filter.$2),
                selectedColor: AppColors.primary.withOpacity(0.18),
                visualDensity: VisualDensity.compact,
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        hasilAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => EmptyState(
            icon: Icons.wifi_off,
            title: 'Gagal memuat hasil',
            subtitle: error.toString(),
            actionLabel: 'Coba Lagi',
            onAction: () => ref.invalidate(hasilSeleksiAdminProvider(_filter)),
          ),
          data: (rows) {
            if (rows.isEmpty) {
              return const EmptyState(
                icon: Icons.leaderboard_outlined,
                title: 'Belum ada hasil',
                subtitle: 'Jalankan proses perangkingan untuk membuat hasil '
                    'seleksi.',
              );
            }
            return Column(
              children:
                  rows.map((row) => _buildHasilCard(context, row)).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _summaryChip(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepRow(
    int number,
    String title,
    String subtitle,
    String actionLabel,
    VoidCallback onTap, {
    required bool enabled,
    bool done = false,
  }) {
    final color = done ? AppColors.success : AppColors.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: color.withOpacity(0.14),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: done
                  ? Icon(Icons.check, size: 14, color: color)
                  : Text(
                      '$number',
                      style: TextStyle(
                        fontSize: 11,
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            height: 30,
            child: TextButton(
              onPressed: enabled ? onTap : null,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                actionLabel,
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHasilCard(BuildContext context, Map<String, dynamic> row) {
    final pendaftar = row['pendaftar'] as Map<String, dynamic>?;
    final jurusan = row['jurusan'] as Map<String, dynamic>?;
    final status = row['status_diterima'] as String? ?? 'cadangan';
    final color = switch (status) {
      'diterima' => AppColors.success,
      'cadangan' => AppColors.warning,
      _ => AppColors.error,
    };
    final label = switch (status) {
      'diterima' => 'Diterima',
      'cadangan' => 'Cadangan',
      _ => 'Tidak Diterima',
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withOpacity(0.12),
              child: Text(
                '${row['peringkat'] ?? '-'}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pendaftar?['nama_lengkap'] as String? ?? '-',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${pendaftar?['no_pendaftaran'] ?? '-'} · '
                    '${jurusan?['kode'] ?? 'Belum ada kuota'} · '
                    'skor ${row['skor_akhir']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
            StatusBadge(label: label, color: color),
          ],
        ),
      ),
    );
  }
}
