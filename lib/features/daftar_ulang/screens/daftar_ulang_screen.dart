import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/daftar_ulang.dart';
import 'package:ppdb_smk/core/models/pendaftar.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/daftar_ulang_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';
import 'package:ppdb_smk/shared/widgets/status_badge.dart';

/// Daftar ulang online untuk peserta yang diterima/cadangan.
class DaftarUlangScreen extends ConsumerStatefulWidget {
  const DaftarUlangScreen({super.key});

  @override
  ConsumerState<DaftarUlangScreen> createState() => _DaftarUlangScreenState();
}

class _DaftarUlangScreenState extends ConsumerState<DaftarUlangScreen> {
  bool _bersedia = false;
  bool _isSubmitting = false;
  bool _isUploading = false;

  @override
  Widget build(BuildContext context) {
    final pendaftarAsync = ref.watch(currentPendaftarProvider);
    final daftarUlangAsync = ref.watch(daftarUlangSayaProvider);
    final pendaftar = pendaftarAsync.valueOrNull;

    if (pendaftarAsync.isLoading || daftarUlangAsync.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (pendaftar == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Daftar Ulang')),
        body: const EmptyState(
          icon: Icons.how_to_reg,
          title: 'Belum Ada Data Pendaftaran',
          subtitle: 'Daftar ulang hanya tersedia bagi peserta yang diterima.',
        ),
      );
    }

    final eligible = pendaftar.status == StatusPendaftaran.diterima ||
        pendaftar.status == StatusPendaftaran.cadangan ||
        pendaftar.status == StatusPendaftaran.daftarUlang ||
        pendaftar.status == StatusPendaftaran.resmiDiterima;

    if (!eligible) {
      return Scaffold(
        appBar: AppBar(title: const Text('Daftar Ulang')),
        body: EmptyState(
          icon: Icons.lock_clock,
          title: 'Belum Tersedia',
          subtitle: 'Daftar ulang akan terbuka setelah hasil seleksi '
              'diumumkan dan Anda dinyatakan diterima/cadangan.',
          actionLabel: 'Lihat Pengumuman',
          onAction: () => context.go(AppRoutes.pengumuman),
        ),
      );
    }

    final daftarUlang = daftarUlangAsync.valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Ulang')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(currentPendaftarProvider);
          ref.invalidate(daftarUlangSayaProvider);
          await ref.read(daftarUlangSayaProvider.future);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildStatusBanner(pendaftar, daftarUlang),
              const SizedBox(height: 16),
              _buildInfoCard(pendaftar, daftarUlang),
              const SizedBox(height: 16),
              if (daftarUlang?.isDikonfirmasi == true)
                _buildConfirmedCard(pendaftar, daftarUlang!)
              else if (daftarUlang?.isGugur == true)
                _buildGugurCard(daftarUlang!)
              else ...[
                _buildFormCard(daftarUlang),
                const SizedBox(height: 16),
                _buildSubmitButton(pendaftar, daftarUlang),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBanner(Pendaftar pendaftar, DaftarUlang? daftarUlang) {
    final isCadangan = pendaftar.status == StatusPendaftaran.cadangan;
    final isFinal = pendaftar.status == StatusPendaftaran.resmiDiterima;
    final color = isCadangan ? AppColors.accent : AppColors.success;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
        ),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(
            isCadangan ? Icons.hourglass_bottom : Icons.emoji_events,
            color: color,
            size: 36,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCadangan
                      ? 'Anda di Daftar Cadangan'
                      : 'Selamat, Anda Diterima!',
                  style: AppTheme.display(size: 16, color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  isCadangan
                      ? 'Konfirmasi kesediaan Anda untuk masuk daftar cadangan.'
                      : isFinal
                          ? 'Daftar ulang selesai. Anda resmi menjadi peserta '
                              'didik baru SMK Nusantara 1.'
                          : 'Selesaikan daftar ulang sebelum batas waktu.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(Pendaftar pendaftar, DaftarUlang? daftarUlang) {
    final batas = daftarUlang?.batasWaktu;
    final lewat = daftarUlang?.isLewatBatas ?? false;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _row('No. Pendaftaran', pendaftar.noPendaftaran ?? '-'),
            _row('Nama', pendaftar.namaLengkap),
            _row(
              'Batas Waktu',
              batas == null
                  ? 'Menunggu jadwal dari panitia'
                  : DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(batas),
            ),
            if (batas != null)
              _row(
                'Sisa Waktu',
                lewat
                    ? 'Lewat batas waktu'
                    : '${daftarUlang!.sisaHari} hari lagi',
              ),
            _row('Status', daftarUlang?.status.label ?? 'Menunggu'),
          ],
        ),
      ),
    );
  }

  Widget _buildFormCard(DaftarUlang? daftarUlang) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Konfirmasi Kesediaan', style: AppTheme.display(size: 17)),
            const SizedBox(height: 8),
            const Text(
              'Dengan mencentang dan mengonfirmasi, Anda menyatakan bersedia '
              'menjadi peserta didik baru dan akan mengikuti seluruh ketentuan '
              'sekolah.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _bersedia,
              onChanged: (value) => setState(() => _bersedia = value ?? false),
              title: const Text(
                'Saya bersedia melakukan daftar ulang',
                style: TextStyle(fontSize: 13),
              ),
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.primary,
              contentPadding: EdgeInsets.zero,
            ),
            const Divider(),
            const SizedBox(height: 4),
            const Text(
              'Bukti Daftar Ulang (Opsional)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            const Text(
              'Unggah bukti transfer/pembayaran atau dokumen tambahan (PDF/JPG/PNG).',
              style: TextStyle(fontSize: 11, color: AppColors.textHint),
            ),
            const SizedBox(height: 10),
            if (daftarUlang?.buktiPath != null)
              Row(
                children: [
                  const Icon(Icons.attach_file,
                      size: 16, color: AppColors.success),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Bukti sudah diunggah',
                      style: TextStyle(fontSize: 12, color: AppColors.success),
                    ),
                  ),
                  TextButton(
                    onPressed: _isUploading ? null : _pickBukti,
                    child: const Text('Ganti', style: TextStyle(fontSize: 12)),
                  ),
                ],
              )
            else
              OutlinedButton.icon(
                onPressed: _isUploading ? null : _pickBukti,
                icon: _isUploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file, size: 18),
                label: Text(_isUploading ? 'Mengunggah...' : 'Upload Bukti'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton(Pendaftar pendaftar, DaftarUlang? daftarUlang) {
    final disabled =
        !_bersedia || _isSubmitting || daftarUlang?.isLewatBatas == true;

    return SizedBox(
      height: 52,
      child: ElevatedButton.icon(
        onPressed: disabled ? null : () => _konfirmasi(pendaftar, daftarUlang),
        icon: _isSubmitting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.check_circle),
        label: Text(_isSubmitting ? 'Memproses...' : 'Konfirmasi Daftar Ulang'),
      ),
    );
  }

  Widget _buildConfirmedCard(Pendaftar pendaftar, DaftarUlang daftarUlang) {
    final isFinal = pendaftar.status == StatusPendaftaran.resmiDiterima;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.verified, size: 56, color: AppColors.success),
            const SizedBox(height: 10),
            Text(
              isFinal ? 'Pendaftaran Selesai' : 'Daftar Ulang Berhasil',
              style: AppTheme.display(size: 20),
            ),
            const SizedBox(height: 6),
            Text(
              isFinal
                  ? 'Anda resmi menjadi peserta didik baru SMK Nusantara 1. '
                      'Tidak ada tahap lain yang perlu diselesaikan.'
                  : daftarUlang.dikonfirmasiAt == null
                      ? 'Konfirmasi Anda telah tercatat.'
                      : 'Dikonfirmasi pada '
                          '${DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(daftarUlang.dikonfirmasiAt!)}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            StatusBadge(
              label: isFinal
                  ? StatusPendaftaran.resmiDiterima.label
                  : StatusDaftarUlang.dikonfirmasi.label,
              color: AppColors.success,
            ),
            if (!isFinal) ...[
              const SizedBox(height: 12),
              const Text(
                'Panitia akan memverifikasi dan menetapkan status akhir Anda. '
                'Pantau halaman status pendaftaran.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textHint,
                  height: 1.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGugurCard(DaftarUlang daftarUlang) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.cancel, size: 56, color: AppColors.error),
            const SizedBox(height: 10),
            const Text(
              'Daftar Ulang Dibatalkan / Gugur',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (daftarUlang.catatan != null) ...[
              const SizedBox(height: 8),
              Text(
                daftarUlang.catatan!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickBukti() async {
    final pendaftar = ref.read(currentPendaftarProvider).valueOrNull;
    if (pendaftar?.id == null) return;

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      Uint8List? bytes = file.bytes;
      if (bytes == null && file.path != null) {
        bytes = await File(file.path!).readAsBytes();
      }
      if (bytes == null) throw Exception('File tidak dapat dibaca');
      if (bytes.length > 5 * 1024 * 1024) {
        throw Exception('Ukuran file maksimal 5 MB');
      }

      setState(() => _isUploading = true);
      final extension = file.name.split('.').last.toLowerCase();
      final mime = extension == 'pdf'
          ? 'application/pdf'
          : extension == 'png'
              ? 'image/png'
              : 'image/jpeg';

      await DaftarUlangService.uploadBukti(
        pendaftarId: pendaftar!.id!,
        bytes: bytes,
        fileName: file.name,
        mimeType: mime,
      );
      ref.invalidate(daftarUlangSayaProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bukti daftar ulang berhasil diunggah.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal upload: $error'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _konfirmasi(
      Pendaftar pendaftar, DaftarUlang? daftarUlang) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Daftar Ulang'),
        content: const Text(
          'Pastikan data Anda sudah benar. Setelah dikonfirmasi, Anda '
          'dinyatakan bersedia menjadi peserta didik baru.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Konfirmasi'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _isSubmitting = true);
    try {
      await DaftarUlangService.konfirmasi(pendaftarId: pendaftar.id!);
      ref.invalidate(currentPendaftarProvider);
      ref.invalidate(daftarUlangSayaProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Daftar ulang berhasil dikonfirmasi.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal konfirmasi: $error'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
