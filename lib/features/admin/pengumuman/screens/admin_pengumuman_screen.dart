import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/pengumuman.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/pengumuman_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';
import 'package:ppdb_smk/shared/widgets/status_badge.dart';

/// Kelola pengumuman PPDB: buat, publikasikan, hapus.
class AdminPengumumanScreen extends ConsumerStatefulWidget {
  const AdminPengumumanScreen({super.key});

  @override
  ConsumerState<AdminPengumumanScreen> createState() =>
      _AdminPengumumanScreenState();
}

class _AdminPengumumanScreenState extends ConsumerState<AdminPengumumanScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final listAsync = ref.watch(pengumumanAdminProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : () => _showCreateDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Buat'),
      ),
      body: listAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.wifi_off,
          title: 'Gagal memuat pengumuman',
          subtitle: error.toString(),
          actionLabel: 'Coba Lagi',
          onAction: () => ref.invalidate(pengumumanAdminProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.campaign_outlined,
              title: 'Belum ada pengumuman',
              subtitle: 'Buat pengumuman untuk menginformasikan jadwal dan '
                  'hasil PPDB kepada pendaftar.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(pengumumanAdminProvider);
              await ref.read(pengumumanAdminProvider.future);
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: items.length,
              itemBuilder: (context, index) =>
                  _buildCard(context, items[index]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCard(BuildContext context, Pengumuman item) {
    final published = item.isPublished;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  published ? Icons.campaign : Icons.edit_note,
                  size: 18,
                  color: published ? AppColors.primary : AppColors.textHint,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.judul,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                StatusBadge(
                  label: published ? 'Dipublikasikan' : 'Draft',
                  color: published ? AppColors.success : AppColors.warning,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              item.konten,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  item.publishedAt != null
                      ? DateFormat('dd MMM yyyy, HH:mm', 'id_ID')
                          .format(item.publishedAt!)
                      : 'Belum dipublikasikan',
                  style: const TextStyle(
                    fontSize: 9,
                    color: AppColors.textHint,
                  ),
                ),
                const Spacer(),
                if (!published)
                  TextButton(
                    onPressed: _busy ? null : () => _publish(item),
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text(
                      'Publikasikan',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                TextButton(
                  onPressed: _busy ? null : () => _delete(item),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text(
                    'Hapus',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateDialog() async {
    final judul = TextEditingController();
    final konten = TextEditingController();
    String tipe = 'umum';
    bool publish = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Buat Pengumuman'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: judul,
                  decoration: const InputDecoration(labelText: 'Judul'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: konten,
                  maxLines: 5,
                  decoration:
                      const InputDecoration(labelText: 'Isi Pengumuman'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: tipe,
                  decoration: const InputDecoration(labelText: 'Tipe'),
                  items: const [
                    DropdownMenuItem(value: 'umum', child: Text('Umum')),
                    DropdownMenuItem(
                      value: 'jadwal',
                      child: Text('Jadwal'),
                    ),
                    DropdownMenuItem(
                      value: 'hasilSeleksi',
                      child: Text('Hasil Seleksi'),
                    ),
                    DropdownMenuItem(
                      value: 'daftarUlang',
                      child: Text('Daftar Ulang'),
                    ),
                  ],
                  onChanged: (value) => setState(() => tipe = value ?? 'umum'),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  value: publish,
                  onChanged: (value) => setState(() => publish = value),
                  title: const Text(
                    'Langsung publikasikan',
                    style: TextStyle(fontSize: 12),
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    final judulText = judul.text.trim();
    final kontenText = konten.text.trim();
    judul.dispose();
    konten.dispose();

    if (ok != true) return;
    if (judulText.isEmpty || kontenText.isEmpty) {
      _snack('Judul dan isi wajib diisi.', isError: true);
      return;
    }

    setState(() => _busy = true);
    try {
      await PengumumanService.create(
        judul: judulText,
        konten: kontenText,
        tipe: tipe,
        publish: publish,
      );
      ref.invalidate(pengumumanAdminProvider);
      ref.invalidate(pengumumanListProvider);
      if (mounted) _snack('Pengumuman berhasil dibuat.');
    } catch (error) {
      if (mounted) _snack('Gagal membuat: $error', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _publish(Pengumuman item) async {
    if (item.id == null) return;
    setState(() => _busy = true);
    try {
      await PengumumanService.publish(item.id!);
      ref.invalidate(pengumumanAdminProvider);
      ref.invalidate(pengumumanListProvider);
      if (mounted) _snack('Pengumuman dipublikasikan.');
    } catch (error) {
      if (mounted) _snack('Gagal publikasi: $error', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Pengumuman item) async {
    if (item.id == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pengumuman?'),
        content: Text('"${item.judul}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _busy = true);
    try {
      await PengumumanService.delete(item.id!);
      ref.invalidate(pengumumanAdminProvider);
      ref.invalidate(pengumumanListProvider);
      if (mounted) _snack('Pengumuman dihapus.');
    } catch (error) {
      if (mounted) _snack('Gagal menghapus: $error', isError: true);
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
