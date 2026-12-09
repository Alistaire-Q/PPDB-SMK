import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/jurusan.dart';
import 'package:ppdb_smk/core/models/periode_ppdb.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/jurusan_service.dart';
import 'package:ppdb_smk/core/services/pengaturan_service.dart';
import 'package:ppdb_smk/core/services/periode_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';

/// Pengaturan PPDB: periode, kuota jurusan, dan bobot seleksi.
class AdminPengaturanScreen extends ConsumerStatefulWidget {
  const AdminPengaturanScreen({super.key});

  @override
  ConsumerState<AdminPengaturanScreen> createState() =>
      _AdminPengaturanScreenState();
}

class _AdminPengaturanScreenState extends ConsumerState<AdminPengaturanScreen> {
  final _controllers = <String, TextEditingController>{};
  bool _busy = false;
  bool _initialized = false;

  static const _bobotKeys = <(String, String)>[
    ('bobot_nilai_akademik', 'Bobot nilai akademik (maks)'),
    ('bobot_zonasi', 'Bobot jalur zonasi (maks)'),
    ('bobot_prestasi', 'Bobot prestasi (maks)'),
    ('bobot_afirmasi', 'Bobot afirmasi (maks)'),
    ('bobot_perpindahan', 'Bobot perpindahan (maks)'),
    ('kuota_cadangan_persen', 'Kuota cadangan (%)'),
    ('batas_daftar_ulang_hari', 'Batas daftar ulang (hari)'),
    ('tahun_ajaran_aktif', 'Tahun ajaran aktif'),
  ];

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _initControllers(Map<String, String> settings) {
    if (_initialized) return;
    for (final entry in _bobotKeys) {
      _controllers[entry.$1] = TextEditingController(
        text: settings[entry.$1] ?? '',
      );
    }
    _initialized = true;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(pengaturanProvider, (previous, next) {
      final settings = next.valueOrNull;
      if (settings != null) _initControllers(settings);
    });

    final settings = ref.watch(pengaturanProvider).valueOrNull;
    if (settings != null) _initControllers(settings);

    final periodeAsync = ref.watch(allPeriodeProvider);
    final jurusanAsync = ref.watch(allJurusanProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildBobotCard(),
        const SizedBox(height: 12),
        _buildPeriodeCard(periodeAsync),
        const SizedBox(height: 12),
        _buildJurusanCard(jurusanAsync),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildBobotCard() {
    final settings = ref.watch(pengaturanProvider);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bobot & Pengaturan Seleksi',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            const Text(
              'Nilai disimpan sebagai teks dan dibaca oleh Edge Function seleksi.',
              style: TextStyle(fontSize: 10, color: AppColors.textHint),
            ),
            const SizedBox(height: 12),
            if (settings.isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (settings.hasError)
              EmptyState(
                icon: Icons.wifi_off,
                title: 'Gagal memuat pengaturan',
                subtitle: settings.error.toString(),
                actionLabel: 'Coba Lagi',
                onAction: () => ref.invalidate(pengaturanProvider),
              )
            else
              ..._bobotKeys.map((entry) {
                final controller = _controllers[entry.$1];
                if (controller == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    controller: controller,
                    keyboardType: entry.$1 == 'tahun_ajaran_aktif'
                        ? TextInputType.text
                        : TextInputType.number,
                    decoration: InputDecoration(
                      labelText: entry.$2,
                      isDense: true,
                    ),
                  ),
                );
              }),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _busy || settings.isLoading ? null : _savePengaturan,
                icon: _busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined, size: 18),
                label: Text(_busy ? 'Menyimpan...' : 'Simpan Pengaturan'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodeCard(AsyncValue<List<PeriodePpdb>> periodeAsync) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Periode & Gelombang',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _busy ? null : _showPeriodeDialog,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text(
                    'Tambah',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            periodeAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (error, _) => Text(
                'Gagal memuat periode: $error',
                style: const TextStyle(fontSize: 11, color: AppColors.error),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const Text(
                    'Belum ada periode.',
                    style: TextStyle(fontSize: 11, color: AppColors.textHint),
                  );
                }
                return Column(
                  children: items.map((periode) {
                    final format = DateFormat('dd MMM yyyy', 'id_ID');
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: periode.aktif
                              ? AppColors.primary.withOpacity(0.4)
                              : AppColors.divider,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${periode.tahunAjaran} · Gelombang ${periode.gelombang}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${format.format(periode.tanggalBuka)} sampai '
                                  '${format.format(periode.tanggalTutup)}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (periode.aktif)
                            const Padding(
                              padding: EdgeInsets.only(right: 6),
                              child: Icon(
                                Icons.check_circle,
                                size: 16,
                                color: AppColors.success,
                              ),
                            )
                          else
                            TextButton(
                              onPressed: _busy || periode.id == null
                                  ? null
                                  : () => _setAktif(periode.id!),
                              style: TextButton.styleFrom(
                                minimumSize: Size.zero,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                              ),
                              child: const Text(
                                'Aktifkan',
                                style: TextStyle(fontSize: 10),
                              ),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJurusanCard(AsyncValue<List<Jurusan>> jurusanAsync) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kuota Jurusan',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            jurusanAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (error, _) => Text(
                'Gagal memuat jurusan: $error',
                style: const TextStyle(fontSize: 11, color: AppColors.error),
              ),
              data: (items) => Column(
                children: items.map((jurusan) {
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      child: Text(
                        jurusan.kode,
                        style: const TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    title: Text(
                      jurusan.nama,
                      style: const TextStyle(fontSize: 11),
                    ),
                    subtitle: Text(
                      'Kuota ${jurusan.kuota} · Terisi ${jurusan.terisi} · '
                      'Peminat ${jurusan.peminat}',
                      style: const TextStyle(fontSize: 9),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      onPressed: _busy || jurusan.id == null
                          ? null
                          : () => _showKuotaDialog(jurusan),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _savePengaturan() async {
    final values = <String, String>{};
    for (final entry in _bobotKeys) {
      final text = _controllers[entry.$1]?.text.trim() ?? '';
      if (entry.$1 != 'tahun_ajaran_aktif') {
        final number = int.tryParse(text);
        if (number == null || number < 0) {
          _snack('${entry.$2} harus berupa angka.', isError: true);
          return;
        }
        if (entry.$1 == 'kuota_cadangan_persen' && number > 100) {
          _snack('${entry.$2} harus berada di antara 0 dan 100.',
              isError: true);
          return;
        }
      }
      values[entry.$1] = text;
    }

    setState(() => _busy = true);
    try {
      await PengaturanService.setMany(values);
      ref.invalidate(pengaturanProvider);
      if (mounted) _snack('Pengaturan berhasil disimpan.');
    } catch (error) {
      if (mounted) _snack('Gagal menyimpan: $error', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setAktif(String id) async {
    setState(() => _busy = true);
    try {
      await PeriodeService.setAktif(id);
      ref.invalidate(allPeriodeProvider);
      ref.invalidate(periodeAktifProvider);
      if (mounted) _snack('Gelombang berhasil diaktifkan.');
    } catch (error) {
      if (mounted) _snack('Gagal mengaktifkan: $error', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showPeriodeDialog() async {
    final currentYear =
        ref.read(pengaturanProvider).valueOrNull?['tahun_ajaran_aktif'] ??
            AppConstants.defaultTahunAjaran;
    final startYear =
        int.tryParse(currentYear.split('/').first) ?? DateTime.now().year;
    final tahun = TextEditingController(text: currentYear);
    final gelombang = TextEditingController(text: '1');
    final keterangan = TextEditingController();
    DateTime buka = DateTime(startYear, 1, 1);
    DateTime tutup = DateTime(startYear, 2, 28);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final format = DateFormat('dd MMM yyyy', 'id_ID');
          return AlertDialog(
            title: const Text('Tambah Periode'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: tahun,
                    decoration: const InputDecoration(
                      labelText: 'Tahun Ajaran',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: gelombang,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Gelombang',
                    ),
                  ),
                  const SizedBox(height: 10),
                  _dateTile(
                    'Tanggal Buka',
                    format.format(buka),
                    () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: buka,
                        firstDate: DateTime(2025),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) setDialogState(() => buka = picked);
                    },
                  ),
                  _dateTile(
                    'Tanggal Tutup',
                    format.format(tutup),
                    () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: tutup,
                        firstDate: DateTime(2025),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) setDialogState(() => tutup = picked);
                    },
                  ),
                  TextField(
                    controller: keterangan,
                    decoration: const InputDecoration(labelText: 'Keterangan'),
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
          );
        },
      ),
    );

    final tahunText = tahun.text.trim();
    final gelombangValue = int.tryParse(gelombang.text.trim());
    final keteranganText = keterangan.text.trim();
    tahun.dispose();
    gelombang.dispose();
    keterangan.dispose();

    if (ok != true) return;
    if (tahunText.isEmpty || gelombangValue == null || gelombangValue < 1) {
      _snack('Tahun ajaran dan gelombang wajib valid.', isError: true);
      return;
    }
    if (!tutup.isAfter(buka)) {
      _snack('Tanggal tutup harus setelah tanggal buka.', isError: true);
      return;
    }

    setState(() => _busy = true);
    try {
      await PeriodeService.save(
        tahunAjaran: tahunText,
        tanggalBuka: buka,
        tanggalTutup: tutup,
        gelombang: gelombangValue,
        keterangan: keteranganText.isEmpty ? null : keteranganText,
      );
      ref.invalidate(allPeriodeProvider);
      ref.invalidate(periodeAktifProvider);
      if (mounted) _snack('Periode berhasil ditambahkan.');
    } catch (error) {
      if (mounted) _snack('Gagal menambah periode: $error', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _dateTile(String label, String value, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label, style: const TextStyle(fontSize: 12)),
      subtitle: Text(value, style: const TextStyle(fontSize: 11)),
      trailing: const Icon(Icons.calendar_today, size: 16),
      onTap: onTap,
    );
  }

  Future<void> _showKuotaDialog(Jurusan jurusan) async {
    final controller = TextEditingController(text: '${jurusan.kuota}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Kuota ${jurusan.kode}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Jumlah kuota'),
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
    );
    final value = int.tryParse(controller.text.trim());
    controller.dispose();
    if (ok != true) return;
    if (value == null || value < 0) {
      _snack('Kuota harus angka >= 0.', isError: true);
      return;
    }

    setState(() => _busy = true);
    try {
      await JurusanService.update(id: jurusan.id!, kuota: value);
      ref.invalidate(allJurusanProvider);
      ref.invalidate(jurusanListProvider);
      ref.invalidate(dashboardStatistikProvider);
      if (mounted) _snack('Kuota berhasil diperbarui.');
    } catch (error) {
      if (mounted) _snack('Gagal memperbarui kuota: $error', isError: true);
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
