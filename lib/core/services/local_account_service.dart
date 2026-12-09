import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/models/app_user.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Akun lokal tanpa backend.
///
/// Dipakai agar alur "Buat Akun Baru" tetap berjalan penuh di perangkat:
/// pendaftaran tidak memanggil Supabase, akun disimpan di
/// [SharedPreferences], dan sesi dipulihkan saat aplikasi dibuka kembali.
class LocalAccountService {
  LocalAccountService._();

  static const _accountsKey = 'ppdb_local_accounts_v1';
  static const _sessionKey = 'ppdb_local_session_v1';
  static const _pendaftarPrefix = 'ppdb_local_pendaftar_v1_';
  static const _statusHistoryPrefix = 'ppdb_local_status_history_v1_';
  static const _daftarUlangPrefix = 'ppdb_local_daftar_ulang_v1_';

  static Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  static String _hash(String email, String password) {
    // Salt tetap hanya untuk mencegah kata sandi tersimpan sebagai teks
    // biasa di penyimpanan lokal prototipe.
    return sha256
        .convert(utf8.encode('ppdb-local::$email::$password'))
        .toString();
  }

  static Future<List<Map<String, dynamic>>> _accounts() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    } catch (_) {
      // Data rusak: mulai dari daftar kosong.
    }
    return <Map<String, dynamic>>[];
  }

  static Future<void> _saveAccounts(List<Map<String, dynamic>> accounts) async {
    final prefs = await _prefs();
    await prefs.setString(_accountsKey, jsonEncode(accounts));
  }

  static AppUser _toUser(Map<String, dynamic> account) {
    return AppUser(
      id: account['id'] as String,
      email: account['email'] as String,
      namaLengkap: account['nama_lengkap'] as String?,
      noHp: account['no_hp'] as String?,
      role: UserRole.calonSiswa,
      createdAt: DateTime.tryParse(account['created_at'] as String? ?? ''),
    );
  }

  /// Simpan akun baru (atau perbarui akun dengan email yang sama) lalu
  /// jadikan sesi aktif. Tidak ada request jaringan sama sekali.
  static Future<AppUser> register({
    required String namaLengkap,
    required String email,
    required String password,
    String? noHp,
  }) async {
    final normalized = email.trim().toLowerCase();
    final accounts = await _accounts();
    final now = DateTime.now();
    final index = accounts.indexWhere(
      (account) => account['email'] == normalized,
    );
    final id = index >= 0
        ? accounts[index]['id'] as String
        : 'local-${now.microsecondsSinceEpoch}';
    final account = <String, dynamic>{
      'id': id,
      'email': normalized,
      'nama_lengkap': namaLengkap.trim(),
      'no_hp': noHp?.trim(),
      'password_hash': _hash(normalized, password),
      'created_at':
          index >= 0 ? accounts[index]['created_at'] : now.toIso8601String(),
    };
    if (index >= 0) {
      accounts[index] = account;
    } else {
      accounts.add(account);
    }
    await _saveAccounts(accounts);
    final prefs = await _prefs();
    await prefs.setString(_sessionKey, normalized);
    return _toUser(account);
  }

  /// Cocokkan email + kata sandi dengan akun lokal.
  static Future<AppUser?> authenticate({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    final accounts = await _accounts();
    for (final account in accounts) {
      if (account['email'] == normalized &&
          account['password_hash'] == _hash(normalized, password)) {
        final prefs = await _prefs();
        await prefs.setString(_sessionKey, normalized);
        return _toUser(account);
      }
    }
    return null;
  }

  /// Apakah email sudah terdaftar secara lokal.
  static Future<bool> hasAccount(String email) async {
    final normalized = email.trim().toLowerCase();
    final accounts = await _accounts();
    return accounts.any((account) => account['email'] == normalized);
  }

  /// Pulihkan sesi lokal (dipanggil saat aplikasi dibuka).
  static Future<AppUser?> restoreSession() async {
    final prefs = await _prefs();
    final email = prefs.getString(_sessionKey);
    if (email == null || email.isEmpty) return null;
    final accounts = await _accounts();
    for (final account in accounts) {
      if (account['email'] == email) return _toUser(account);
    }
    return null;
  }

  static Future<void> signOut() async {
    final prefs = await _prefs();
    await prefs.remove(_sessionKey);
  }

  /// Ubah kata sandi akun lokal.
  static Future<void> changePassword(
    String email,
    String newPassword,
  ) async {
    final normalized = email.trim().toLowerCase();
    final accounts = await _accounts();
    final index = accounts.indexWhere(
      (account) => account['email'] == normalized,
    );
    if (index < 0) return;
    accounts[index]['password_hash'] = _hash(normalized, newPassword);
    await _saveAccounts(accounts);
  }

  /// Simpan formulir milik akun lokal agar tidak hilang saat halaman dimuat
  /// ulang.
  static Future<void> savePendaftar(
    String userId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await _prefs();
    await prefs.setString('$_pendaftarPrefix$userId', jsonEncode(data));
  }

  static Future<Map<String, dynamic>?> loadPendaftar(String userId) async {
    final prefs = await _prefs();
    final raw = prefs.getString('$_pendaftarPrefix$userId');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // Abaikan data rusak.
    }
    return null;
  }

  /// Simpan riwayat tahapan agar lembar disposisi tetap konsisten setelah
  /// halaman dimuat ulang.
  static Future<void> saveStatusHistory(
    String userId,
    List<Map<String, dynamic>> history,
  ) async {
    final prefs = await _prefs();
    await prefs.setString('$_statusHistoryPrefix$userId', jsonEncode(history));
  }

  static Future<List<Map<String, dynamic>>> loadStatusHistory(
    String userId,
  ) async {
    final prefs = await _prefs();
    final raw = prefs.getString('$_statusHistoryPrefix$userId');
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    } catch (_) {
      // Abaikan data rusak.
    }
    return <Map<String, dynamic>>[];
  }

  /// Simpan status daftar ulang lokal agar tahap akhir tetap tersimpan.
  static Future<void> saveDaftarUlang(
    String userId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await _prefs();
    await prefs.setString('$_daftarUlangPrefix$userId', jsonEncode(data));
  }

  static Future<Map<String, dynamic>?> loadDaftarUlang(String userId) async {
    final prefs = await _prefs();
    final raw = prefs.getString('$_daftarUlangPrefix$userId');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // Abaikan data rusak.
    }
    return null;
  }
}
