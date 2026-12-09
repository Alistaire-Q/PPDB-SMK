import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ppdb_smk/app/app.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/auth_service.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/local_account_service.dart';
import 'package:ppdb_smk/features/auth/screens/login_screen.dart';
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

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DemoSession.end();
  });
  tearDown(DemoSession.end);

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => const Stream.empty()),
          currentProfileProvider.overrideWith((ref) async => null),
          currentPendaftarProvider.overrideWith((ref) async => null),
          jurusanListProvider.overrideWith((ref) async => const []),
          periodeAktifProvider.overrideWith((ref) async => null),
          notifikasiUnreadProvider.overrideWith((ref) async => 0),
        ],
        child: const PPDBApp(),
      ),
    );
    appRouter.go(AppRoutes.login);
    await tester.pumpAndSettle();
  }

  testWidgets('Buat akun lokal langsung masuk Beranda tanpa backend',
      (tester) async {
    await pumpApp(tester);
    expect(find.text('Lanjutkan Saja'), findsNothing);
    expect(find.text('BUAT AKUN BARU'), findsOneWidget);

    await tester.tap(find.text('BUAT AKUN BARU'));
    await tester.pumpAndSettle();
    expect(find.text('Buat Akun Baru'), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(5));
    await tester.enterText(fields.at(0), 'Qarrar');
    await tester.enterText(fields.at(1), 'qarrar@example.com');
    await tester.enterText(fields.at(2), '081234567890');
    await tester.enterText(fields.at(3), 'rahasia123');
    await tester.enterText(fields.at(4), 'rahasia123');

    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    await tester.ensureVisible(find.text('Daftar'));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(DemoSession.isActive, isTrue);
    expect(DemoSession.localUser?.email, 'qarrar@example.com');
    expect(find.text('BELUM TERDAFTAR'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('akun lokal dapat masuk kembali lewat halaman login',
      (tester) async {
    await LocalAccountService.register(
      namaLengkap: 'Qarrar',
      email: 'qarrar@example.com',
      password: 'rahasia123',
      noHp: '081234567890',
    );
    await pumpApp(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'qarrar@example.com');
    await tester.enterText(fields.at(1), 'rahasia123');
    await tester.ensureVisible(find.text('MASUK'));
    await tester.tap(find.text('MASUK'));
    await tester.pumpAndSettle();

    expect(DemoSession.isActive, isTrue);
    expect(DemoSession.localUser?.namaLengkap, 'Qarrar');
    expect(find.text('BELUM TERDAFTAR'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('validasi login dan dialog lupa kata sandi berfungsi',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const LoginScreen()));

    await tester.ensureVisible(find.text('MASUK'));
    await tester.tap(find.text('MASUK'));
    await tester.pump();
    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

    await tester.ensureVisible(find.text('Lupa kata sandi?'));
    await tester.tap(find.text('Lupa kata sandi?'));
    await tester.pumpAndSettle();
    expect(find.text('Atur Ulang Kata Sandi'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Atur Ulang Kata Sandi'), findsNothing);

    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pump();
    expect(find.byTooltip('Sembunyikan kata sandi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
