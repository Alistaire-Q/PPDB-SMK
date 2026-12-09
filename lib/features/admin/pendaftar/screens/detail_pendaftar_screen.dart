import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/dokumen.dart';
import 'package:ppdb_smk/core/models/status_history.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/dokumen_service.dart';
import 'package:ppdb_smk/core/services/pendaftaran_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';
import 'package:ppdb_smk/shared/widgets/status_badge.dart';
import 'package:url_launcher/url_launcher.dart';

/// Detail pendaftar + verifikasi berkas untuk admin/operator.
class DetailPendaftarScreen extends ConsumerWidget {
  const DetailPendaftarScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(pendaftarDetailProvider(id));

    return detailAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => EmptyState(
        icon: Icons.cloud_off,
        title: 'Gagal memuat detail',
        subtitle: error.toString(),
        actionLabel: 'Coba Lagi',
        onAction: () => ref.invalidate(pendaftarDetailProvider(id)),
      ),
      data: (row) {
        if (row == null) {
          return const EmptyState(
            icon: Icons.person_off_outlined,
            title: 'Pendaftar tidak ditemukan',
          );
        }
        return _buildContent(context, ref, row);
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> row,
  ) {
    final status = StatusPendaftaran.values.firstWhere(
      (e) => e.name == row['status'],
      orElse: () => StatusPendaftaran.draft,
    );
    final j1 = row['jurusan_1'] as Map<String, dynamic>?;
    final j2 = row['jurusan_2'] as Map<String, dynamic>?;
    final dokumen = (row['dokumen'] as List?)
            ?.map((e) => Dokumen.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        <Dokumen>[];
    final histories = (row['status_history'] as List?)
            ?.map((e) => StatusHistory.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        <StatusHistory>[];
    histories.sort((a, b) {
      final da = a.createdAt ?? DateTime(2000);
      final db = b.createdAt ?? DateTime(2000);
      return da.compareTo(db);
    });
    final hasilList = _firstMap(row['hasil'] ?? row['hasil_seleksi']);
    final hasil = hasilList;
    final daftarUlang = _firstMap(row['daftar_ulang']);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(pendaftarDetailProvider(id));
        await ref.read(pendaftarDetailProvider(id).future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _headerCard(context, ref, row, status),
          const SizedBox(height: 12),
          if (status == StatusPendaftaran.submitted ||
              status == StatusPendaftaran.verifikasi)
            _verificationActions(context, ref),
          if (status == StatusPendaftaran.submitted ||
              status == StatusPendaftaran.verifikasi)
            const SizedBox(height: 12),
          if (status == StatusPendaftaran.revisi && row['catatan'] != null)
            _noteBox(
              row['catatan'] as String,
              AppColors.error,
              Icons.info_outline,
            ),
          _section('Data Pribadi', [
            _row('Nama Lengkap', row['nama_lengkap']),
            _row('NISN', row['nisn']),
            _row('NIK', row['nik']),
            _row(
              'Tempat / Tanggal Lahir',
              '${row['tempat_lahir']}, '
                  '${_date(row['tanggal_lahir'])}',
            ),
            _row('Jenis Kelamin', row['jenis_kelamin']),
            _row('Agama', row['agama']),
            _row('No. HP', row['no_hp']),
            _row('Email', row['email']),
            _row(
              'Alamat',
              '${row['alamat']}, RT ${row['rt']}/RW ${row['rw']}, '
                  '${row['kelurahan']}, ${row['kecamatan']}, '
                  '${row['kabupaten']}, ${row['provinsi']} ${row['kode_pos']}',
            ),
          ]),
          const SizedBox(height: 12),
          _section('Data Orang Tua / Wali', [
            _row('Ayah', '${row['nama_ayah']} (${row['pekerjaan_ayah']})'),
            _row('HP Ayah', row['no_hp_ayah']),
            _row('Ibu', '${row['nama_ibu']} (${row['pekerjaan_ibu']})'),
            _row('HP Ibu', row['no_hp_ibu']),
            _row('Wali', row['nama_wali']),
            _row('Penghasilan', row['penghasilan_ortu']),
          ]),
          const SizedBox(height: 12),
          _section('Asal Sekolah', [
            _row('Sekolah', row['asal_sekolah']),
            _row('NPSN', row['npsn']),
            _row('Alamat Sekolah', row['alamat_sekolah']),
            _row('Nilai Rata-rata', row['nilai_rata_rata']),
          ]),
          const SizedBox(height: 12),
          _section('Pilihan & Jalur', [
            _row(
              'Jurusan 1',
              j1 == null ? '-' : '${j1['kode']} / ${j1['nama']}',
            ),
            _row(
              'Jurusan 2',
              j2 == null ? '-' : '${j2['kode']} / ${j2['nama']}',
            ),
            _row(
              'Jalur',
              JalurSeleksi.values
                  .firstWhere(
                    (e) => e.name == row['jalur_seleksi'],
                    orElse: () => JalurSeleksi.prestasiAkademik,
                  )
                  .label,
            ),
            if (row['jarak_km'] != null)
              _row('Jarak Domisili', '${row['jarak_km']} km'),
            if (row['prestasi_level'] != null)
              _row('Tingkat Prestasi', row['prestasi_level']),
          ]),
          const SizedBox(height: 12),
          _dokumenSection(context, ref, dokumen),
          if (hasil != null) ...[
            const SizedBox(height: 12),
            _hasilSection(hasil),
          ],
          if (daftarUlang != null) ...[
            const SizedBox(height: 12),
            _daftarUlangSection(daftarUlang),
          ],
          const SizedBox(height: 12),
          _riwayatSection(histories),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _headerCard(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> row,
    StatusPendaftaran status,
  ) {
    final nama = row['nama_lengkap'] as String? ?? '-';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white.withOpacity(0.2),
                child: Text(
                  nama.isNotEmpty ? nama[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      row['no_pendaftaran'] as String? ?? 'Draft',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(label: status.label, color: Colors.white),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.phone, size: 14, color: Colors.white70),
              const SizedBox(width: 6),
              Text(
                row['no_hp'] as String? ?? '-',
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
              const SizedBox(width: 16),
              const Icon(Icons.calendar_today, size: 13, color: Colors.white70),
              const SizedBox(width: 6),
              Text(
                _date(row['created_at']),
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _verificationActions(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _verifikasi(context, ref, false),
            icon: const Icon(Icons.edit_note, size: 18),
            label: const Text('Minta Revisi'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _verifikasi(context, ref, true),
            icon: const Icon(Icons.verified, size: 18),
            label: const Text('Verifikasi'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
            ),
          ),
        ),
      ],
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _row(String label, dynamic value) {
    final text = (value == null || value.toString().trim().isEmpty)
        ? '-'
        : value.toString();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dokumenSection(
    BuildContext context,
    WidgetRef ref,
    List<Dokumen> dokumen,
  ) {
    return _section('Berkas Persyaratan', [
      if (dokumen.isEmpty)
        const Text(
          'Belum ada berkas yang diunggah.',
          style: TextStyle(fontSize: 11, color: AppColors.textHint),
        )
      else
        ...dokumen.map((doc) {
          final color = switch (doc.statusVerifikasi) {
            StatusVerifikasi.valid => AppColors.success,
            StatusVerifikasi.tidakValid => AppColors.error,
            StatusVerifikasi.menunggu => AppColors.warning,
          };
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.divider),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.description, size: 18, color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doc.jenisDokumen.label,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            doc.fileName ?? doc.filePath,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textHint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(
                      label: doc.statusVerifikasi.label,
                      color: color,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => _openDokumen(context, doc),
                      icon: const Icon(Icons.visibility_outlined, size: 15),
                      label: const Text(
                        'Lihat',
                        style: TextStyle(fontSize: 11),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                      ),
                    ),
                    const Spacer(),
                    _miniAction(
                      'Valid',
                      AppColors.success,
                      () => _verifikasiDokumen(
                        context,
                        ref,
                        doc,
                        StatusVerifikasi.valid,
                      ),
                    ),
                    const SizedBox(width: 4),
                    _miniAction(
                      'Tidak Valid',
                      AppColors.error,
                      () => _verifikasiDokumen(
                        context,
                        ref,
                        doc,
                        StatusVerifikasi.tidakValid,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
    ]);
  }

  Widget _miniAction(String label, Color color, VoidCallback onTap) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(label, style: const TextStyle(fontSize: 10)),
    );
  }

  Widget _hasilSection(Map<String, dynamic> hasil) {
    final status = hasil['status_diterima'] as String? ?? 'cadangan';
    final color = switch (status) {
      'diterima' => AppColors.success,
      'cadangan' => AppColors.warning,
      _ => AppColors.error,
    };
    return _section('Hasil Seleksi', [
      _row('Status', status),
      _row('Skor Akhir', hasil['skor_akhir']),
      _row('Skor Zonasi', hasil['skor_zonasi']),
      _row('Skor Prestasi', hasil['skor_prestasi']),
      _row('Skor Afirmasi', hasil['skor_afirmasi']),
      _row('Peringkat', hasil['peringkat']),
      _row('Keterangan', hasil['keterangan']),
      const SizedBox(height: 6),
      StatusBadge(label: status, color: color),
    ]);
  }

  Widget _daftarUlangSection(Map<String, dynamic> daftarUlang) {
    return _section('Daftar Ulang', [
      _row('Status', daftarUlang['status']),
      _row('Konfirmasi', daftarUlang['konfirmasi'] == true ? 'Ya' : 'Belum'),
      _row('Batas Waktu', _date(daftarUlang['batas_waktu'])),
      _row('Dikonfirmasi', _date(daftarUlang['dikonfirmasi_at'])),
      _row('Bukti', daftarUlang['bukti_path']),
      _row('Catatan', daftarUlang['catatan']),
    ]);
  }

  Widget _riwayatSection(List<StatusHistory> histories) {
    return _section('Riwayat Status', [
      if (histories.isEmpty)
        const Text(
          'Belum ada riwayat.',
          style: TextStyle(fontSize: 11, color: AppColors.textHint),
        )
      else
        ...histories.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.circle, size: 8, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.status.label,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (item.catatan != null)
                        Text(
                          item.catatan!,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      Text(
                        item.createdAt == null
                            ? '-'
                            : DateFormat('dd MMM yyyy, HH:mm', 'id_ID')
                                .format(item.createdAt!),
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.textHint,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ]);
  }

  Widget _noteBox(String text, Color color, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style:
                  const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  String _date(dynamic value) {
    if (value == null) return '-';
    final parsed =
        value is DateTime ? value : DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    return DateFormat('dd MMM yyyy', 'id_ID').format(parsed);
  }

  /// PostgREST mengembalikan objek untuk relasi to-one dan list untuk to-many.
  Map<String, dynamic>? _firstMap(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is List && value.isNotEmpty && value.first is Map) {
      return Map<String, dynamic>.from(value.first as Map);
    }
    return null;
  }

  Future<void> _openDokumen(BuildContext context, Dokumen doc) async {
    try {
      final url = await DokumenService.signedUrl(doc);
      if (!await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        throw Exception('Tidak dapat membuka file');
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membuka berkas: $error'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _verifikasi(
    BuildContext context,
    WidgetRef ref,
    bool diterima,
  ) async {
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
            decoration: const InputDecoration(labelText: 'Catatan revisi'),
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
      ref.invalidate(pendaftarDetailProvider(id));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              diterima
                  ? 'Pendaftar berhasil diverifikasi.'
                  : 'Permintaan revisi dikirim.',
            ),
            backgroundColor: diterima ? AppColors.success : AppColors.warning,
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memproses: $error'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _verifikasiDokumen(
    BuildContext context,
    WidgetRef ref,
    Dokumen doc,
    StatusVerifikasi status,
  ) async {
    if (doc.id == null) return;
    try {
      await DokumenService.verifikasi(doc.id!, status: status);
      ref.invalidate(pendaftarDetailProvider(id));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status berkas: ${status.label}'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memperbarui berkas: $error'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}
