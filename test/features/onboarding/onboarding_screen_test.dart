import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/features/onboarding/screens/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('tiga halaman onboarding dapat dibaca dan dinavigasi',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme, home: const OnboardingScreen()));

    expect(find.text('KARTU PESERTA'), findsOneWidget);
    await tester.tap(find.text('Lihat Panduan'));
    await tester.pumpAndSettle();
    expect(find.text('LEMBAR DISPOSISI'), findsOneWidget);

    await tester.tap(find.text('Lanjut ke Pengumuman'));
    await tester.pumpAndSettle();
    expect(find.text('SURAT KETERANGAN'), findsOneWidget);
    expect(find.text('Masuk ke Akun'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
