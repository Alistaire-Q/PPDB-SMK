import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/auth_service.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/features/pendaftaran/screens/pendaftaran_screen.dart';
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

  testWidgets('formulir demo memuat langkah data pribadi tanpa error',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => const Stream.empty()),
          currentPendaftarProvider.overrideWith((ref) async => null),
          jurusanListProvider.overrideWith((ref) async => const []),
          periodeAktifProvider.overrideWith((ref) async => null),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PendaftaranScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('A.1 / Data Pribadi'), findsOneWidget);
    expect(find.text('demo@ppdb.local'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('draf demo dapat berpindah ke langkah A.2 dan menyimpan draf',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentPendaftarProvider.overrideWith(
            (ref) async => DemoData.pendaftar!
                .copyWith(status: StatusPendaftaran.draft),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PendaftaranScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('A.2 / Data Orang Tua / Wali'), findsWidgets);
    expect(find.byKey(const Key('parent-phone-field')), findsOneWidget);
    expect(find.text('Status Tempat Tinggal *'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('save-draft-button')),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const Key('save-draft-button')));
    await tester.pumpAndSettle();
    expect(find.text('Draf pendaftaran berhasil disimpan.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A.4 hanya menampilkan satu jurusan dan jalur prestasi',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentPendaftarProvider.overrideWith(
            (ref) async => DemoData.pendaftar!
                .copyWith(status: StatusPendaftaran.draft),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PendaftaranScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
    }

    expect(find.text('A.4 / Pilihan Jurusan'), findsOneWidget);
    expect(find.text('Jurusan Pilihan 2 (Opsional)'), findsNothing);
    expect(find.text('Zonasi'), findsNothing);
    expect(find.text('Afirmasi'), findsNothing);
    expect(find.text('Perpindahan Tugas'), findsNothing);
    expect(find.text('Prestasi Akademik'), findsOneWidget);
    expect(find.text('Prestasi Non-Akademik'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A.5 tidak menampilkan KTP dan memakai TKA', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentPendaftarProvider.overrideWith(
            (ref) async => DemoData.pendaftar!
                .copyWith(status: StatusPendaftaran.draft),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const PendaftaranScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
    }

    expect(find.text('A.5 / Unggah Berkas'), findsOneWidget);
    expect(find.text('KTP Orang Tua'), findsNothing);
    expect(find.text('SKHUN'), findsNothing);
    expect(find.text('TKA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
