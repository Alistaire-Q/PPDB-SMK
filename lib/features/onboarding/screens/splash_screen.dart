import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/services/auth_service.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';
import 'package:ppdb_smk/shared/widgets/ink_paper.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _bootstrap();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _controller.duration = Duration.zero;
    }
    if (!_controller.isAnimating && !_controller.isCompleted) {
      _controller.forward();
    }
  }

  Future<void> _bootstrap() async {
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;

    final prefs = await SharedPreferences.getInstance();
    final seenOnboarding = prefs.getBool('onboarding_seen') ?? false;
    if (!mounted) return;

    if (!seenOnboarding) {
      context.go(AppRoutes.onboarding);
      return;
    }
    if (!SupabaseService.isAuthenticated) {
      context.go(AppRoutes.login);
      return;
    }

    final profile = await AuthService.getCurrentProfile();
    if (!mounted) return;
    final isStaff = profile?.isAdmin == true || profile?.isOperator == true;
    context.go(isStaff ? AppRoutes.adminDashboard : AppRoutes.home);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: Stack(
        children: [
          const Positioned.fill(child: MeridianLines()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
              child: FadeTransition(
                opacity: _opacity,
                child: Column(
                  children: [
                    const Spacer(),
                    Container(
                      width: 128,
                      height: 128,
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: AppColors.paper,
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: AppColors.accent, width: 1.5),
                        ),
                      ),
                      child: Image.asset(
                        AppConstants.schoolLogo,
                        width: 104,
                        height: 104,
                        fit: BoxFit.contain,
                        semanticLabel: 'Logo SMK Nusantara 1',
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      AppConstants.schoolName.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: AppTheme.display(size: 29, color: AppColors.onInk),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'PENERIMAAN PESERTA DIDIK BARU',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.lime,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .6,
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Divider(
                        color: AppColors.accent, indent: 96, endIndent: 96),
                    const SizedBox(height: 14),
                    const Text(
                      'Maju Bersama, Siap Kerja',
                      style:
                          TextStyle(color: AppColors.onInkMuted, fontSize: 13),
                    ),
                    const Spacer(),
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppColors.lime),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Menyiapkan kartu peserta Anda',
                      style:
                          TextStyle(color: AppColors.onInkMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
