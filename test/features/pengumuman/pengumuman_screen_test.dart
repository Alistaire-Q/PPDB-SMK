import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/features/pengumuman/screens/pengumuman_screen.dart';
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

  testWidgets('surat keterangan menampilkan hasil dan aksi pada ponsel',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
            theme: AppTheme.lightTheme, home: const PengumumanScreen())));
    await tester.pumpAndSettle();

    expect(find.text('SURAT KETERANGAN'), findsOneWidget);
    expect(find.text('DITERIMA'), findsOneWidget);
    await tester.ensureVisible(find.text('Unduh Surat Keterangan (PDF)'));
    expect(find.text('Lanjutkan Daftar Ulang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
