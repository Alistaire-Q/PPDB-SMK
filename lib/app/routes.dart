import 'package:go_router/go_router.dart';
import 'package:ppdb_smk/app/admin_shell.dart';
import 'package:ppdb_smk/app/main_shell.dart';
import 'package:ppdb_smk/core/services/auth_service.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

// Auth & onboarding
import 'package:ppdb_smk/features/onboarding/screens/onboarding_screen.dart';
import 'package:ppdb_smk/features/onboarding/screens/splash_screen.dart';
import 'package:ppdb_smk/features/auth/screens/login_screen.dart';
import 'package:ppdb_smk/features/auth/screens/register_screen.dart';

// Main screens (calon siswa)
import 'package:ppdb_smk/features/home/screens/home_screen.dart';
import 'package:ppdb_smk/features/pendaftaran/screens/pendaftaran_screen.dart';
import 'package:ppdb_smk/features/pendaftaran/screens/kartu_pendaftaran_screen.dart';
import 'package:ppdb_smk/features/status/screens/status_screen.dart';
import 'package:ppdb_smk/features/pengumuman/screens/pengumuman_screen.dart';
import 'package:ppdb_smk/features/daftar_ulang/screens/daftar_ulang_screen.dart';
import 'package:ppdb_smk/features/jurusan/screens/jurusan_detail_screen.dart';
import 'package:ppdb_smk/features/profil/screens/profil_screen.dart';
import 'package:ppdb_smk/features/notifikasi/screens/notifikasi_screen.dart';

// Admin screens
import 'package:ppdb_smk/features/admin/dashboard/screens/admin_dashboard_screen.dart';
import 'package:ppdb_smk/features/admin/pendaftar/screens/daftar_pendaftar_screen.dart';
import 'package:ppdb_smk/features/admin/pendaftar/screens/detail_pendaftar_screen.dart';
import 'package:ppdb_smk/features/admin/seleksi/screens/admin_seleksi_screen.dart';
import 'package:ppdb_smk/features/admin/daftar_ulang/screens/admin_daftar_ulang_screen.dart';
import 'package:ppdb_smk/features/admin/pengumuman/screens/admin_pengumuman_screen.dart';
import 'package:ppdb_smk/features/admin/pengaturan/screens/admin_pengaturan_screen.dart';
import 'package:ppdb_smk/features/admin/laporan/screens/admin_laporan_screen.dart';
import 'package:ppdb_smk/features/admin/users/screens/admin_users_screen.dart';

/// Route names
class AppRoutes {
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/';
  static const String pendaftaran = '/pendaftaran';
  static const String status = '/status';
  static const String pengumuman = '/pengumuman';
  static const String profil = '/profil';
  static const String jurusanDetail = '/jurusan/:kode';
  static const String kartuPendaftaran = '/kartu-pendaftaran';
  static const String daftarUlang = '/daftar-ulang';
  static const String notifikasi = '/notifikasi';

  // Admin routes
  static const String adminDashboard = '/admin';
  static const String adminPendaftar = '/admin/pendaftar';
  static const String adminPendaftarDetail = '/admin/pendaftar/:id';
  static const String adminSeleksi = '/admin/seleksi';
  static const String adminDaftarUlang = '/admin/daftar-ulang';
  static const String adminPengumuman = '/admin/pengumuman';
  static const String adminPengaturan = '/admin/pengaturan';
  static const String adminLaporan = '/admin/laporan';
  static const String adminUsers = '/admin/users';

  static bool isPublic(String location) =>
      location == splash ||
      location == onboarding ||
      location == login ||
      location == register;

  static bool isAdminArea(String location) =>
      location == adminDashboard || location.startsWith('$adminDashboard/');
}

/// Router configuration
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  redirect: (context, state) async {
    final location = state.matchedLocation;

    // Mode demo: akses UI tanpa sesi Supabase. Data contoh hanya ada di
    // memori, sehingga area admin dibuka khusus untuk pratinjau operator.
    if (DemoSession.isActive) {
      if (location == AppRoutes.splash ||
          location == AppRoutes.login ||
          location == AppRoutes.register) {
        return DemoSession.isOperator
            ? AppRoutes.adminDashboard
            : AppRoutes.home;
      }
      if (AppRoutes.isAdminArea(location) && !DemoSession.isOperator) {
        return AppRoutes.home;
      }
      return null;
    }

    final isLoggedIn = SupabaseService.isAuthenticated;

    if (!isLoggedIn) {
      return AppRoutes.isPublic(location) ? null : AppRoutes.login;
    }

    if (location == AppRoutes.login || location == AppRoutes.register) {
      final profile = await AuthService.getCurrentProfile();
      final isStaff = profile?.isAdmin == true || profile?.isOperator == true;
      return isStaff ? AppRoutes.adminDashboard : AppRoutes.home;
    }

    // Hanya staff yang boleh masuk area admin.
    if (AppRoutes.isAdminArea(location)) {
      final profile = await AuthService.getCurrentProfile();
      final isStaff = profile?.isAdmin == true || profile?.isOperator == true;
      if (!isStaff) return AppRoutes.home;
    }

    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      builder: (context, state) => const OnboardingScreen(),
    ),

    // Auth routes (no bottom nav)
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.register,
      builder: (context, state) => const RegisterScreen(),
    ),

    // Main app with bottom navigation (calon siswa)
    ShellRoute(
      builder: (context, state, child) => MainShell(child: child),
      routes: [
        GoRoute(
          path: AppRoutes.home,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: HomeScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.pendaftaran,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: PendaftaranScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.status,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: StatusScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.pengumuman,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: PengumumanScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.profil,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: ProfilScreen(),
          ),
        ),
      ],
    ),

    // Halaman pendukung (tanpa bottom nav)
    GoRoute(
      path: AppRoutes.jurusanDetail,
      builder: (context, state) => JurusanDetailScreen(
        kode: state.pathParameters['kode'] ?? '',
      ),
    ),
    GoRoute(
      path: AppRoutes.kartuPendaftaran,
      builder: (context, state) => const KartuPendaftaranScreen(),
    ),
    GoRoute(
      path: AppRoutes.daftarUlang,
      builder: (context, state) => const DaftarUlangScreen(),
    ),
    GoRoute(
      path: AppRoutes.notifikasi,
      builder: (context, state) => const NotifikasiScreen(),
    ),

    // Admin routes
    ShellRoute(
      builder: (context, state, child) => AdminShell(child: child),
      routes: [
        GoRoute(
          path: AppRoutes.adminDashboard,
          builder: (context, state) => const AdminDashboardScreen(),
        ),
        GoRoute(
          path: AppRoutes.adminPendaftar,
          builder: (context, state) => const DaftarPendaftarScreen(),
        ),
        GoRoute(
          path: AppRoutes.adminPendaftarDetail,
          builder: (context, state) => DetailPendaftarScreen(
            id: state.pathParameters['id'] ?? '',
          ),
        ),
        GoRoute(
          path: AppRoutes.adminSeleksi,
          builder: (context, state) => const AdminSeleksiScreen(),
        ),
        GoRoute(
          path: AppRoutes.adminDaftarUlang,
          builder: (context, state) => const AdminDaftarUlangScreen(),
        ),
        GoRoute(
          path: AppRoutes.adminPengumuman,
          builder: (context, state) => const AdminPengumumanScreen(),
        ),
        GoRoute(
          path: AppRoutes.adminPengaturan,
          builder: (context, state) => const AdminPengaturanScreen(),
        ),
        GoRoute(
          path: AppRoutes.adminLaporan,
          builder: (context, state) => const AdminLaporanScreen(),
        ),
        GoRoute(
          path: AppRoutes.adminUsers,
          builder: (context, state) => const AdminUsersScreen(),
        ),
      ],
    ),
  ],
);
