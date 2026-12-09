import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/auth_service.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/features/home/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'sb_publishable_test',
      debug: false,
    );
  });

  setUp(DemoSession.start);
  tearDown(DemoSession.end);

  Future<void> pumpHome(WidgetTester tester,
      {Size size = const Size(390, 844)}) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => const Stream.empty()),
          currentProfileProvider.overrideWith((ref) async => null),
          currentPendaftarProvider.overrideWith((ref) async => null),
          notifikasiUnreadProvider.overrideWith((ref) async => 1),
        ],
        child:
            MaterialApp(theme: AppTheme.lightTheme, home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('kartu peserta dan papan kuota tampil tanpa overflow',
      (tester) async {
    await pumpHome(tester);

    expect(find.text('KARTU PESERTA'), findsOneWidget);
    expect(find.text('Papan Kuota Jurusan'), findsOneWidget);
    expect(find.text('TJKT'), findsOneWidget);
    expect(find.byTooltip('Buka notifikasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('beranda dapat digulir sampai panduan pendaftaran',
      (tester) async {
    await pumpHome(tester, size: const Size(360, 740));

    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();

    expect(find.text('Baca Panduan Pendaftaran'), findsOneWidget);
    await tester.tap(find.text('Baca Panduan Pendaftaran'));
    await tester.pumpAndSettle();
    expect(find.text('Dokumen pendaftaran'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('data demo menggantikan error provider sebelumnya',
      (tester) async {
    DemoSession.end();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(jurusanListProvider);
    await container.read(jurusanListProvider.future).then<void>(
          (_) => fail('Request dummy seharusnya gagal'),
          onError: (_) {},
        );
    expect(container.read(jurusanListProvider).hasError, isTrue);

    DemoSession.start();
    await tester.pump();
    await tester.pump();
    final jurusan = await container.read(jurusanListProvider.future);
    final periode = await container.read(periodeAktifProvider.future);
    expect(jurusan, isNotEmpty);
    expect(jurusan.first.kode, 'TJKT');
    expect(periode, isNotNull);
    expect(container.read(jurusanListProvider).hasError, isFalse);
    await tester.pumpAndSettle();
  });
}
