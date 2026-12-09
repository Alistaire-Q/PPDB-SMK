import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/statistik.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/features/admin/dashboard/screens/admin_dashboard_screen.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  testWidgets('dashboard operator menampilkan buku besar tanpa overflow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardStatistikProvider
              .overrideWith((ref) async => const DashboardStatistik()),
          statistikHarianProvider(7).overrideWith((ref) async => const []),
          jurusanListProvider.overrideWith((ref) async => const []),
          seleksiSummaryProvider.overrideWith((ref) async => const {}),
          recentPendaftarProvider.overrideWith((ref) async => const []),
          pengaturanProvider.overrideWith((ref) async => const {}),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: AdminDashboardScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Buku Besar PPDB'), findsOneWidget);
    expect(find.text('Antrean Verifikasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
