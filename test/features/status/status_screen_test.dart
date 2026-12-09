import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/pendaftaran_service.dart';
import 'package:ppdb_smk/features/status/screens/status_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
        url: 'https://example.supabase.co',
        publishableKey: 'sb_publishable_test',
        debug: false);
  });
  setUp(DemoSession.start);
  tearDown(DemoSession.end);

  testWidgets('lembar disposisi menampilkan lima tahap pada ponsel',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
            theme: AppTheme.lightTheme, home: const StatusScreen())));
    await tester.pumpAndSettle();

    expect(find.text('Perjalanan Pendaftaran'), findsOneWidget);
    expect(find.text('TAHAP'), findsOneWidget);
    expect(find.text('5 / Daftar ulang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tahap maju otomatis setelah 30 detik pada mode simulasi',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
            theme: AppTheme.lightTheme, home: const StatusScreen())));
    await tester.pumpAndSettle();

    expect(find.textContaining('Simulasi status'), findsOneWidget);
    final before = DemoData.pendaftar!.status;
    final expected = PendaftaranService.nextSimulatedStatus(before);
    expect(expected, isNotNull);

    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();

    expect(DemoData.pendaftar!.status, expected);
    expect(tester.takeException(), isNull);
  });
}
