import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';

void main() {
  testWidgets('EmptyState menampilkan judul dan aksi', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: EmptyState(
            icon: Icons.inbox,
            title: 'Belum ada data',
            subtitle: 'Data akan muncul di sini.',
            actionLabel: 'Muat Ulang',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Belum ada data'), findsOneWidget);
    expect(find.text('Data akan muncul di sini.'), findsOneWidget);

    await tester.tap(find.text('Muat Ulang'));
    await tester.pump();

    expect(tapped, isTrue);
  });
}
