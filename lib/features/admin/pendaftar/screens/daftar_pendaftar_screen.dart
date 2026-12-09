import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/pendaftaran_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';
import 'package:ppdb_smk/shared/widgets/status_badge.dart';

/// Daftar & verifikasi pendaftar untuk operator/admin.
class DaftarPendaftarScreen extends ConsumerStatefulWidget {
  const DaftarPendaftarScreen({super.key});

  @override
  ConsumerState<DaftarPendaftarScreen> createState() =>
      _DaftarPendaftarScreenState();
}

class _DaftarPendaftarScreenState extends ConsumerState<DaftarPendaftarScreen> {
  final _searchController = TextEditingController();
  StatusPendaftaran? _status;

  static const _filters = <(String, StatusPendaftaran?)>[
    ('Semua', null),
    ('Menunggu', StatusPendaftaran.submitted),
    ('Verifikasi', StatusPendaftaran.verifikasi),
    ('Revisi', StatusPendaftaran.revisi),
    ('Terverifikasi', StatusPendaftaran.terverifikasi),
    ('Diterima', StatusPendaftaran.diterima),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  AdminPendaftarQuery get _query => AdminPendaftarQuery(
        search: _searchController.text.trim(),
        status: _status,
      );

  @override
  Widget build(BuildContext context) {
    final rowsAsync = ref.watch(daftarPendaftarAdminProvider(_query));

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cari nama, NISN, atau no. pendaftaran...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              SizedBox(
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
            ],
          ),
        ),
        Expanded(
          child: rowsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => EmptyState(
              icon: Icons.wifi_off,
              title: 'Gagal memuat data',
              subtitle: error.toString(),
              actionLabel: 'Coba Lagi',
              onAction: () =>
                  ref.invalidate(daftarPendaftarAdminProvider(_query)),
            ),
            data: (rows) {
              if (rows.isEmpty) {
                return const EmptyState(
                  icon: Icons.people_outline,
                  title: 'Tidak ada pendaftar',
                  subtitle: 'Belum ada data yang cocok dengan filter ini.',
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(daftarPendaftarAdminProvider(_query));
                  await ref.read(daftarPendaftarAdminProvider(_query).future);
                },
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: rows.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                        child: Text(
                          '${rows.length} pendaftar ditemukan',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      );
                    }
                    return _buildCard(context, rows[index - 1]);
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCard(BuildContext context, Map<String, dynamic> row) {
    final status = StatusPendaftaran.values.firstWhere(
      (e) => e.name == row['status'],
      orElse: () => StatusPendaftaran.draft,
    );
    final j1 = row['jurusan_1'] as Map<String, dynamic>?;
    final j2 = row['jurusan_2'] as Map<String, dynamic>?;
    final hasil = row['hasil'];
    final hasilRow = hasil is List && hasil.isNotEmpty
        ? Map<String, dynamic>.from(hasil.first as Map)
        : hasil is Map
            ? Map<String, dynamic>.from(hasil)
            : null;
    final createdAt = row['created_at'] != null
        ? DateTime.tryParse(row['created_at'] as String)
        : null;
    final bisaVerifikasi = status == StatusPendaftaran.submitted ||
        status == StatusPendaftaran.verifikasi;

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
                    row['no_pendaftaran'] as String? ?? '-',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textHint,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _statusBadge(status),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              row['nama_lengkap'] as String? ?? '-',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _infoChip(Icons.school, j1?['kode'] as String? ?? '-'),
                if (j2 != null)
                  _infoChip(Icons.alt_route, j2['kode'] as String? ?? '-'),
                _infoChip(
                  Icons.route,
                  JalurSeleksi.values
                      .firstWhere(
                        (e) => e.name == row['jalur_seleksi'],
                        orElse: () => JalurSeleksi.prestasiAkademik,
                      )
                      .label,
                ),
                _infoChip(
                  Icons.grade,
                  'Nilai ${row['nilai_rata_rata'] ?? '-'}',
                ),
                if (hasilRow != null)
                  _infoChip(
                    Icons.emoji_events,
                    'Skor ${hasilRow['skor_akhir'] ?? '-'}',
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    createdAt == null
                        ? '-'
                        : DateFormat('dd MMM yyyy', 'id_ID').format(createdAt),
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
                if (bisaVerifikasi) ...[
                  _miniButton(
                    'Revisi',
                    AppColors.error,
                    () => _verifikasi(row['id'] as String, false),
                  ),
                  const SizedBox(width: 4),
                  _miniButton(
                    'Verifikasi',
                    AppColors.success,
                    () => _verifikasi(row['id'] as String, true),
                  ),
                ],
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 13,
                  color: AppColors.textHint,
                ),
              ],
            ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: () =>
                  context.go('${AppRoutes.adminPendaftar}/${row['id']}'),
              icon: const Icon(Icons.fact_check_outlined, size: 18),
              label: const Text('Buka Detail Berkas'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniButton(String label, Color color, VoidCallback onTap) {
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

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppColors.textHint),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  StatusBadge _statusBadge(StatusPendaftaran status) {
    switch (status) {
      case StatusPendaftaran.terverifikasi:
      case StatusPendaftaran.diterima:
      case StatusPendaftaran.resmiDiterima:
        return StatusBadge.success(status.label);
      case StatusPendaftaran.submitted:
      case StatusPendaftaran.verifikasi:
        return StatusBadge.warning(status.label);
      case StatusPendaftaran.revisi:
      case StatusPendaftaran.tidakDiterima:
      case StatusPendaftaran.gugur:
        return StatusBadge.error(status.label);
      default:
        return StatusBadge.info(status.label);
    }
  }

  Future<void> _verifikasi(String id, bool diterima) async {
    String? catatan;
    if (!diterima) {
      final controller = TextEditingController();
      catatan = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Minta Revisi'),
          content: TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Catatan untuk pendaftar',
              hintText: 'Contoh: scan rapor kurang jelas',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(
                ctx,
                controller.text.trim().isEmpty
                    ? 'Berkas perlu diperbaiki.'
                    : controller.text.trim(),
              ),
              child: const Text('Kirim'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (catatan == null) return;
    }

    try {
      await PendaftaranService.verifikasiBerkas(
        id,
        diterima: diterima,
        catatan: catatan,
      );
      ref.invalidate(daftarPendaftarAdminProvider(_query));
      ref.invalidate(pendaftarDetailProvider(id));
      ref.invalidate(dashboardStatistikProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              diterima
                  ? 'Berkas diverifikasi dan dinyatakan valid.'
                  : 'Permintaan revisi dikirim ke pendaftar.',
            ),
            backgroundColor: diterima ? AppColors.success : AppColors.warning,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memproses: $error'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}
