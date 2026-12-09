import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ppdb_smk/app/app.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/local_account_service.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Format tanggal Bahasa Indonesia (DateFormat locale 'id_ID').
  await initializeDateFormatting('id_ID', null);

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFFFFFFFF),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Initialize Supabase
  await SupabaseService.initialize();

  // Pulihkan akun lokal (dibuat tanpa backend) agar pengguna tetap masuk
  // setelah halaman dimuat ulang.
  final localUser = await LocalAccountService.restoreSession();
  if (localUser != null) {
    DemoSession.startAsUser(localUser);
    final saved = await LocalAccountService.loadPendaftar(localUser.id);
    if (saved != null) {
      DemoData.restoreLocalPendaftar(localUser.id, saved);
    }
    final statusHistory =
        await LocalAccountService.loadStatusHistory(localUser.id);
    if (statusHistory.isNotEmpty) {
      DemoData.restoreLocalStatusHistory(localUser.id, statusHistory);
    }
    final daftarUlang = await LocalAccountService.loadDaftarUlang(localUser.id);
    if (daftarUlang != null) {
      DemoData.restoreLocalDaftarUlang(localUser.id, daftarUlang);
    }
  }

  runApp(
    const ProviderScope(
      child: PPDBApp(),
    ),
  );
}
