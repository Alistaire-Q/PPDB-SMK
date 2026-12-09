import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/auth_service.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

/// Profil & pengaturan akun calon siswa.
class ProfilScreen extends ConsumerWidget {
  const ProfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final user = SupabaseService.currentUser;
    final nama = profile?.namaLengkap ??
        user?.userMetadata?['nama_lengkap'] as String? ??
        'Calon Siswa';
    final email = profile?.email ?? user?.email ?? '-';
    final noHp = profile?.noHp ?? '-';

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(currentProfileProvider);
          await ref.read(currentProfileProvider.future);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              const SizedBox(height: 20),
              CircleAvatar(
                radius: 48,
                backgroundColor: AppColors.primary.withOpacity(0.1),
                child: Text(
                  nama.isNotEmpty ? nama[0].toUpperCase() : '?',
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                nama,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              Text(
                email,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Calon Siswa',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (noHp != '-')
                Text(
                  noHp,
                  style: const TextStyle(
                    color: AppColors.textHint,
                    fontSize: 12,
                  ),
                ),
              const SizedBox(height: 24),
              const Divider(),
              _buildMenuItem(
                context,
                icon: Icons.person_outline,
                label: 'Edit Profil',
                onTap: () => _showEditProfile(context, ref, nama, noHp),
              ),
              _buildMenuItem(
                context,
                icon: Icons.description_outlined,
                label: 'Kartu Pendaftaran',
                onTap: () => context.push(AppRoutes.kartuPendaftaran),
              ),
              _buildMenuItem(
                context,
                icon: Icons.track_changes,
                label: 'Status Pendaftaran',
                onTap: () => context.go(AppRoutes.status),
              ),
              _buildMenuItem(
                context,
                icon: Icons.lock_outline,
                label: 'Ubah Password',
                onTap: () => _showChangePassword(context),
              ),
              _buildMenuItem(
                context,
                icon: Icons.help_outline,
                label: 'Bantuan & FAQ',
                onTap: () => _showHelp(context),
              ),
              _buildMenuItem(
                context,
                icon: Icons.info_outline,
                label: 'Tentang Aplikasi',
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'PPDB SMK',
                    applicationVersion: '1.0.0',
                    applicationLegalese: '© ${DateTime.now().year} PPDB SMK',
                    children: const [
                      Text(
                        'Aplikasi Penerimaan Peserta Didik Baru SMK '
                        'berbasis Flutter dan Supabase.',
                      ),
                    ],
                  );
                },
              ),
              const Divider(),
              _buildMenuItem(
                context,
                icon: Icons.logout,
                label: 'Keluar',
                color: AppColors.error,
                onTap: () => _logout(context),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? AppColors.textSecondary),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: color ?? AppColors.textPrimary,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: AppColors.textHint,
      ),
      onTap: onTap,
    );
  }

  Future<void> _showEditProfile(
    BuildContext context,
    WidgetRef ref,
    String nama,
    String noHp,
  ) async {
    final namaController = TextEditingController(text: nama);
    final noHpController = TextEditingController(text: noHp == '-' ? '' : noHp);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: namaController,
              decoration: const InputDecoration(labelText: 'Nama Lengkap'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noHpController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'No. HP'),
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
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved != true) return;
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) return;

    try {
      await SupabaseService.client.from('profiles').update({
        'nama_lengkap': namaController.text.trim(),
        'no_hp': noHpController.text.trim(),
      }).eq('id', userId);

      ref.invalidate(currentProfileProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil berhasil diperbarui.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memperbarui profil: $error'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      namaController.dispose();
      noHpController.dispose();
    }
  }

  Future<void> _showChangePassword(BuildContext context) async {
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    String? error;
    bool loading = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Ubah Password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: newController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password Baru'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmController,
                obscureText: true,
                decoration:
                    const InputDecoration(labelText: 'Konfirmasi Password'),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: const TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: loading ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: loading
                  ? null
                  : () async {
                      if (newController.text.length < 6) {
                        setState(() => error = 'Password minimal 6 karakter');
                        return;
                      }
                      if (newController.text != confirmController.text) {
                        setState(() => error = 'Password tidak cocok');
                        return;
                      }
                      setState(() {
                        loading = true;
                        error = null;
                      });
                      try {
                        await AuthService.changePassword(newController.text);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Password berhasil diubah.'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      } catch (e) {
                        setState(() {
                          loading = false;
                          error = e.toString();
                        });
                      }
                    },
              child: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    newController.dispose();
    confirmController.dispose();
  }

  void _showHelp(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (ctx, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: const [
            Text(
              'Bantuan & FAQ',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            _FaqItem(
              question: 'Bagaimana cara mendaftar?',
              answer:
                  'Buka menu Daftar, lengkapi 5 langkah formulir, unggah berkas '
                  'wajib, lalu submit. Nomor pendaftaran akan dibuat otomatis.',
            ),
            _FaqItem(
              question: 'Berkas apa saja yang wajib diunggah?',
              answer:
                  'Pas foto, ijazah/SKL, rapor semester 1-5, akta kelahiran, '
                  'kartu keluarga, dan KTP orang tua. Dokumen pendukung jalur '
                  'seleksi bersifat opsional sesuai jalur yang dipilih.',
            ),
            _FaqItem(
              question: 'Mengapa status saya "Revisi"?',
              answer:
                  'Panitia menemukan berkas yang kurang jelas/tidak sesuai. '
                  'Periksa catatan pada halaman status, perbaiki berkas, lalu '
                  'submit ulang.',
            ),
            _FaqItem(
              question: 'Kapan hasil seleksi diumumkan?',
              answer:
                  'Hasil diumumkan sesuai jadwal PPDB. Halaman Pengumuman akan '
                  'menampilkan hasil secara otomatis setelah dipublikasikan.',
            ),
            _FaqItem(
              question: 'Apa itu daftar ulang?',
              answer:
                  'Daftar ulang adalah konfirmasi kesediaan bagi peserta yang '
                  'diterima. Lakukan sebelum batas waktu agar tidak dinyatakan gugur.',
            ),
            _FaqItem(
              question: 'Apakah pendaftaran dipungut biaya?',
              answer:
                  'Tidak. Pendaftaran PPDB gratis. Waspadai pihak yang meminta '
                  'pembayaran atas nama panitia.',
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await AuthService.logout();
      if (context.mounted) context.go(AppRoutes.login);
    }
  }
}

class _FaqItem extends StatelessWidget {
  const _FaqItem({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(
        question,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            answer,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
