import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/auth_service.dart';
import 'package:ppdb_smk/shared/widgets/ink_paper.dart';

/// Kerangka panel admin: AppBar, drawer, dan navigasi role-based.
class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.child});

  final Widget child;

  static const _items = [
    _AdminNavItem(
      label: 'Meja Operator',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard,
      route: AppRoutes.adminDashboard,
    ),
    _AdminNavItem(
      label: 'Pendaftar',
      icon: Icons.people_outline,
      activeIcon: Icons.people,
      route: AppRoutes.adminPendaftar,
    ),
    _AdminNavItem(
      label: 'Seleksi & Ranking',
      icon: Icons.leaderboard_outlined,
      activeIcon: Icons.leaderboard,
      route: AppRoutes.adminSeleksi,
    ),
    _AdminNavItem(
      label: 'Daftar Ulang',
      icon: Icons.how_to_reg_outlined,
      activeIcon: Icons.how_to_reg,
      route: AppRoutes.adminDaftarUlang,
    ),
    _AdminNavItem(
      label: 'Pengumuman',
      icon: Icons.campaign_outlined,
      activeIcon: Icons.campaign,
      route: AppRoutes.adminPengumuman,
    ),
    _AdminNavItem(
      label: 'Pengaturan PPDB',
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings,
      route: AppRoutes.adminPengaturan,
    ),
    _AdminNavItem(
      label: 'Laporan & Ekspor',
      icon: Icons.download_outlined,
      activeIcon: Icons.download,
      route: AppRoutes.adminLaporan,
    ),
    _AdminNavItem(
      label: 'Manajemen User',
      icon: Icons.manage_accounts_outlined,
      activeIcon: Icons.manage_accounts,
      route: AppRoutes.adminUsers,
    ),
  ];

  String _title(String location) {
    if (RegExp(r'^/admin/pendaftar/[^/]+').hasMatch(location)) {
      return 'Detail Pendaftar';
    }
    for (final item in _items) {
      if (location == item.route) return item.label;
    }
    return 'Panel Admin';
  }

  String _subtitle(String location, String tahunAjaran) {
    if (location == AppRoutes.adminDashboard) {
      return 'Periode $tahunAjaran / Buku besar pendaftaran';
    }
    if (location == AppRoutes.adminPendaftar) {
      return 'Kelola data & verifikasi berkas pendaftar';
    }
    return 'PPDB SMK';
  }

  int _selectedIndex(String location) {
    if (location.startsWith(AppRoutes.adminPendaftar)) return 1;
    for (var i = 0; i < _items.length; i++) {
      if (location == _items[i].route) return i;
    }
    return 0;
  }

  bool _isDetail(String location) =>
      RegExp(r'^/admin/pendaftar/[^/]+').hasMatch(location);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final tahunAjaran =
        ref.watch(pengaturanProvider).valueOrNull?['tahun_ajaran_aktif'] ??
            AppConstants.defaultTahunAjaran;
    final selected = _selectedIndex(location);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 82,
        flexibleSpace: const MeridianLines(),
        leading: _isDetail(location)
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.pop(),
              )
            : null,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_title(location)),
            Text(
              _subtitle(location, tahunAjaran),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.normal,
                color: AppColors.lime,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(dashboardStatistikProvider);
              ref.invalidate(jurusanListProvider);
              ref.invalidate(seleksiSummaryProvider);
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration:
                  const BoxDecoration(gradient: AppColors.headerGradient),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                      color: AppColors.paper,
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(AppConstants.schoolLogo),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    profile?.namaLengkap ?? 'Panitia PPDB',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${profile?.role.label ?? 'Admin'} • '
                    '${profile?.email ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < _items.length; i++)
              ListTile(
                leading: Icon(
                  selected == i ? _items[i].activeIcon : _items[i].icon,
                  color: selected == i ? AppColors.primary : null,
                ),
                title: Text(
                  _items[i].label,
                  style: TextStyle(
                    fontWeight:
                        selected == i ? FontWeight.w600 : FontWeight.normal,
                    color: selected == i ? AppColors.primary : null,
                  ),
                ),
                selected: selected == i,
                selectedTileColor: AppColors.accentLight,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                minVerticalPadding: 12,
                onTap: () {
                  Navigator.pop(context);
                  if (location != _items[i].route) {
                    context.go(_items[i].route);
                  }
                },
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const Text('Lihat Aplikasi Siswa'),
              onTap: () {
                Navigator.pop(context);
                context.go(AppRoutes.home);
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.error),
              title: const Text(
                'Keluar',
                style: TextStyle(color: AppColors.error),
              ),
              onTap: () async {
                Navigator.pop(context);
                await AuthService.logout();
                if (context.mounted) context.go(AppRoutes.login);
              },
            ),
          ],
        ),
      ),
      body: child,
    );
  }
}

class _AdminNavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;

  const _AdminNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
  });
}
