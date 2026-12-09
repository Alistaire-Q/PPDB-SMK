import 'package:flutter/foundation.dart';
import 'package:ppdb_smk/core/models/app_user.dart';

/// Sesi lokal aplikasi: mengizinkan akses UI tanpa sesi Supabase.
///
/// Dipakai untuk dua hal:
/// - [startAsUser]: akun yang baru dibuat lewat "Buat Akun Baru" (tanpa
///   backend) langsung masuk sebagai calon siswa;
/// - [start]: pratinjau area operator dengan data contoh.
///
/// Sesi ini hanya tersimpan di memori dan otomatis berakhir saat pengguna
/// menekan "Keluar".
class DemoSession {
  DemoSession._();

  static final _notifier = _DemoSessionNotifier();

  /// Perubahan sesi dapat dipantau oleh provider agar data lokal menggantikan
  /// hasil request Supabase yang sebelumnya gagal atau masih berjalan.
  static Listenable get changes => _notifier;

  static bool get isActive => _notifier.isActive;

  static bool get isOperator => _notifier.isOperator;

  /// True hanya untuk pratinjau data contoh (bukan akun yang didaftarkan).
  static bool get isPreview => _notifier.isPreview;

  /// Akun yang baru didaftarkan secara lokal, jika ada.
  static AppUser? get localUser => _notifier.localUser;

  static String get demoUserId => _notifier.demoUserId;

  /// Pratinjau data contoh: operator atau siswa.
  static void start({bool operator = false}) =>
      _notifier.setActive(true, operator: operator);

  /// Masuk sebagai akun lokal yang baru dibuat.
  static void startAsUser(AppUser user) => _notifier.setLocalUser(user);

  static void end() => _notifier.setActive(false);
}

class _DemoSessionNotifier extends ChangeNotifier {
  bool isActive = false;
  bool isOperator = false;
  bool isPreview = false;
  AppUser? localUser;

  String get demoUserId => isOperator ? 'demo-operator' : 'demo-user';

  void setActive(bool value, {bool operator = false}) {
    final nextOperator = value && operator;
    if (isActive == value &&
        isOperator == nextOperator &&
        isPreview == value &&
        localUser == null) {
      return;
    }
    isActive = value;
    isOperator = nextOperator;
    isPreview = value;
    localUser = null;
    notifyListeners();
  }

  void setLocalUser(AppUser user) {
    isActive = true;
    isOperator = false;
    isPreview = false;
    localUser = user;
    notifyListeners();
  }
}
