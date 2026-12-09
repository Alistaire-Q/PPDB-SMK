import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/daftar_ulang_service.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';
import 'package:ppdb_smk/shared/widgets/status_badge.dart';
import 'package:url_launcher/url_launcher.dart';

/// Verifikasi dan finalisasi daftar ulang peserta.
class AdminDaftarUlangScreen extends ConsumerStatefulWidget {
  const AdminDaftarUlangScreen({super.key});

  @override
  ConsumerState<AdminDaftarUlangScreen> createState() =>
      _AdminDaftarUlangScreenState();
}

class _AdminDaftarUlangScreenState
    extends ConsumerState<AdminDaftarUlangScreen> {
  String? _status;

  static const _filters = <(String, String?)>[
    ('Semua', null),
    ('Menunggu', 'menunggu'),
    ('Dikonfirmasi', 'dikonfirmasi'),
    ('Gugur', 'gugur'),
  ];

  @override
  Widget build(BuildContext context) {
    final rowsAsync = ref.watch(daftarUlangAdminProvider(_status));

    return Column(
      children: [
        Container(
          width: double.infinity,
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final filter = _filters[index];
                return ChoiceChip(
                  label: Text(
                    filter.$1,
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: _status == filter.$2,
                  onSelected: (_) => setState(() => _status = filter.$2),
                  selectedColor: AppColors.primary.withOpacity(0.18),
                  visualDensity: VisualDensity.compact,
                );
              },
            ),
          ),
        ),
        Expanded(
          child: rowsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => EmptyState(
              icon: Icons.wifi_off,
              title: 'Gagal memuat daftar ulang',
              subtitle: error.toString(),
              actionLabel: 'Coba Lagi',
              onAction: () => ref.invalidate(daftarUlangAdminProvider(_status)),
            ),
            data: (rows) {
              if (rows.isEmpty) {
                return const EmptyState(
                  icon: Icons.how_to_reg_outlined,
                  title: 'Belum ada daftar ulang',
                  subtitle: 'Daftar ulang dibuat otomatis setelah hasil '
                      'seleksi dipublikasikan.',
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(daftarUlangAdminProvider(_status));
                  await ref.read(daftarUlangAdminProvider(_status).future);
                },
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(top: 8, bottom: 16),
                  itemCount: rows.length,
                  itemBuilder: (context, index) => _buildCard(rows[index]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCard(Map<String, dynamic> row) {
    final pendaftar = row['pendaftar'] as Map<String, dynamic>?;
    final status = StatusDaftarUlang.values.firstWhere(
      (e) => e.name == row['status'],
      orElse: () => StatusDaftarUlang.menunggu,
    );
    final batas = row['batas_waktu'] != null
        ? DateTime.tryParse(row['batas_waktu'] as String)
        : null;
    final dikonfirmasi = row['dikonfirmasi_at'] != null
        ? DateTime.tryParse(row['dikonfirmasi_at'] as String)
        : null;
    final pendaftarId = row['pendaftar_id'] as String;

    Color color;
    switch (status) {
      case StatusDaftarUlang.dikonfirmasi:
        color = AppColors.success;
        break;
      case StatusDaftarUlang.gugur:
        color = AppColors.error;
        break;
      case StatusDaftarUlang.menunggu:
        color = AppColors.warning;
        break;
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    pendaftar?['nama_lengkap'] as String? ?? '-',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                StatusBadge(label: status.label, color: color),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '${pendaftar?['no_pendaftaran'] ?? '-'} · '
              'NISN ${pendaftar?['nisn'] ?? '-'}',
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textHint,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.schedule,
                  size: 13,
                  color: AppColors.textHint,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Batas: ${batas == null ? '-' : DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(batas)}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                if (dikonfirmasi != null)
                  Text(
                    'Konfirmasi: ${DateFormat('dd MMM', 'id_ID').format(dikonfirmasi)}',
                    style: const TextStyle(
                      fontSize: 9,
                      color: AppColors.success,
                    ),
                  ),
              ],
            ),
            if (row['bukti_path'] != null) ...[
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: () => _openBukti(row['bukti_path'] as String),
                icon: const Icon(Icons.attach_file, size: 14),
                label: const Text(
                  'Lihat Bukti',
                  style: TextStyle(fontSize: 11),
                ),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
            const Divider(height: 16),
            Row(
              children: [
                if (status == StatusDaftarUlang.menunggu)
                  _action(
                    'Gugurkan',
                    AppColors.error,
                    () => _gugurkan(pendaftarId),
                  ),
                const Spacer(),
                if (status == StatusDaftarUlang.dikonfirmasi)
                  _action(
                    'Kembalikan ke Menunggu',
                    AppColors.textSecondary,
                    () => _ubahStatus(
                      pendaftarId,
                      DaftarUlangService.tandaiMenunggu,
                      'Status dikembalikan ke menunggu.',
                    ),
                  ),
                if (status == StatusDaftarUlang.gugur)
                  _action(
                    'Kembalikan ke Menunggu',
                    AppColors.textSecondary,
                    () => _ubahStatus(
                      pendaftarId,
                      DaftarUlangService.tandaiMenunggu,
                      'Status dikembalikan ke menunggu.',
                    ),
                  ),
                if (status == StatusDaftarUlang.dikonfirmasi)
                  _action(
                    'Finalisasi',
                    AppColors.success,
                    () => _finalisasi(pendaftarId),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _action(
    String label,
    Color color,
    VoidCallback onTap, {
    bool hideWhen = false,
  }) {
    if (hideWhen) return const SizedBox.shrink();
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(label, style: const TextStyle(fontSize: 11)),
    );
  }

  Future<void> _openBukti(String path) async {
    try {
      final url = await SupabaseService.createSignedUrl(
        bucket: AppConstants.bucketDokumen,
        path: path,
      );
      if (!await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        throw Exception('Tidak dapat membuka file');
      }
    } catch (error) {
      if (mounted) _snack('Gagal membuka bukti: $error', isError: true);
    }
  }

  Future<void> _finalisasi(String pendaftarId) async {
    final confirmed = await _confirm(
      'Finalisasi Peserta?',
      'Pendaftar akan ditetapkan sebagai siswa baru (resmi diterima).',
    );
    if (!confirmed) return;

    try {
      await DaftarUlangService.finalisasi(pendaftarId);
      ref.invalidate(daftarUlangAdminProvider(_status));
      ref.invalidate(dashboardStatistikProvider);
      if (mounted) _snack('Peserta berhasil difinalisasi.');
    } catch (error) {
      if (mounted) _snack('Gagal finalisasi: $error', isError: true);
    }
  }

  Future<void> _gugurkan(String pendaftarId) async {
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gugurkan Daftar Ulang'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Pendaftar akan dinyatakan gugur karena tidak menyelesaikan '
              'daftar ulang.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Catatan'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text('Gugurkan'),
          ),
        ],
      ),
    );
    final catatan = controller.text.trim();
    controller.dispose();
    if (ok != true) return;

    try {
      await DaftarUlangService.gugurkan(
        pendaftarId,
        catatan: catatan.isEmpty ? null : catatan,
      );
      ref.invalidate(daftarUlangAdminProvider(_status));
      ref.invalidate(dashboardStatistikProvider);
      if (mounted) _snack('Pendaftar dinyatakan gugur.');
    } catch (error) {
      if (mounted) _snack('Gagal memproses: $error', isError: true);
    }
  }

  Future<void> _ubahStatus(
    String pendaftarId,
    Future<void> Function(String) action,
    String successMessage,
  ) async {
    final ok = await _confirm('Ubah Status?', successMessage);
    if (!ok) return;
    try {
      await action(pendaftarId);
      ref.invalidate(daftarUlangAdminProvider(_status));
      ref.invalidate(dashboardStatistikProvider);
      if (mounted) _snack(successMessage);
    } catch (error) {
      if (mounted) _snack('Gagal memproses: $error', isError: true);
    }
  }

  Future<bool> _confirm(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya'),
          ),
        ],
      ),
    );
    return result == true;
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
