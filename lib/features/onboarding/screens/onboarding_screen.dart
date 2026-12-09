import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/shared/widgets/ink_paper.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _OnboardingItem {
  const _OnboardingItem({
    required this.number,
    required this.title,
    required this.description,
    required this.icon,
    required this.cardLabel,
    required this.button,
  });

  final String number;
  final String title;
  final String description;
  final IconData icon;
  final String cardLabel;
  final String button;
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  static const _items = [
    _OnboardingItem(
      number: '01',
      title: 'Satu kartu untuk pendaftaran Anda',
      description:
          'Buat akun, lengkapi formulir, dan unggah dokumen. Nomor pendaftaran tersimpan pada kartu peserta.',
      icon: Icons.badge_outlined,
      cardLabel: 'KARTU PESERTA',
      button: 'Lihat Panduan',
    ),
    _OnboardingItem(
      number: '02',
      title: 'Setiap tahap tercatat dengan jelas',
      description:
          'Periksa hasil verifikasi, catatan perbaikan berkas, dan tahap seleksi pada lembar disposisi pendaftaran.',
      icon: Icons.fact_check_outlined,
      cardLabel: 'LEMBAR DISPOSISI',
      button: 'Lanjut ke Pengumuman',
    ),
    _OnboardingItem(
      number: '03',
      title: 'Surat hasil langsung dari panitia',
      description:
          'Buka pengumuman seleksi, unduh surat keterangan, dan lanjutkan daftar ulang melalui aplikasi.',
      icon: Icons.mark_email_read_outlined,
      cardLabel: 'SURAT KETERANGAN',
      button: 'Masuk ke Akun',
    ),
  ];

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_seen', true);
    if (mounted) context.go(AppRoutes.login);
  }

  void _next() {
    if (_index < _items.length - 1) {
      final reduceMotion = MediaQuery.of(context).disableAnimations;
      _controller.nextPage(
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
      );
    } else {
      _finish();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  Image.asset(
                    AppConstants.schoolLogo,
                    width: 48,
                    height: 32,
                    fit: BoxFit.contain,
                    semanticLabel: 'Logo SMK Nusantara 1',
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'SMK Nusantara 1',
                      style: AppTheme.display(size: 17),
                    ),
                  ),
                  TextButton(onPressed: _finish, child: const Text('Lewati')),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _items.length,
                onPageChanged: (value) => setState(() => _index = value),
                itemBuilder: (context, index) =>
                    _OnboardingPage(item: _items[index]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(
                children: [
                  ...List.generate(
                    _items.length,
                    (index) => Container(
                      width: index == _index ? 26 : 8,
                      height: 5,
                      margin: const EdgeInsets.only(right: 6),
                      color: index == _index
                          ? AppColors.accent
                          : AppColors.divider,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '0${_index + 1} / 0${_items.length}',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                  20, 0, 20, 12 + MediaQuery.paddingOf(context).bottom),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _next,
                  child: Text(_items[_index].button),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.item});
  final _OnboardingItem item;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 238,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Stack(
              children: [
                const Positioned.fill(child: MeridianLines()),
                Center(
                  child: Container(
                    width: 224,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      border: Border.all(color: AppColors.accent),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.cardLabel,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Icon(item.icon, size: 60, color: AppColors.primary),
                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 8),
                        Text(
                          'PPDB ${AppConstants.defaultTahunAjaran}',
                          style: AppTheme.display(size: 15),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  top: 12,
                  child: Text(
                    item.number,
                    style: AppTheme.display(size: 28, color: AppColors.lime),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(item.title, style: AppTheme.display(size: 27)),
          const SizedBox(height: 14),
          Text(
            item.description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.65,
            ),
          ),
        ],
      ),
    );
  }
}
