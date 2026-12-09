import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ppdb_smk/core/models/app_user.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/local_account_service.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

/// Provider untuk auth state
final authStateProvider = StreamProvider<AuthState>((ref) {
  // Mode demo tidak memakai sesi Supabase sama sekali.
  if (DemoSession.isActive) return Stream<AuthState>.empty();
  return SupabaseService.authStateChanges;
});

/// Provider untuk current user profile
final currentUserProvider = FutureProvider<AppUser?>((ref) async {
  if (DemoSession.isActive) return DemoData.currentUser;

  final user = SupabaseService.currentUser;
  if (user == null) return null;

  final profile = await SupabaseService.getById('profiles', user.id);
  if (profile == null) return null;

  return AppUser.fromJson(profile);
});

/// Service untuk autentikasi
class AuthService {
  /// Register calon siswa baru
  static Future<AuthResponse> register({
    required String email,
    required String password,
    required String namaLengkap,
    String? noHp,
  }) async {
    final response = await SupabaseService.signUp(
      email: email,
      password: password,
      data: {
        'nama_lengkap': namaLengkap,
        'no_hp': noHp,
      },
    );

    // Create profile record (trigger DB juga membuat profil; upsert ini
    // hanya melengkapi data jika sesi sudah aktif).
    if (response.user != null && response.session != null) {
      try {
        await SupabaseService.client.from('profiles').upsert({
          'id': response.user!.id,
          'email': email,
          'nama_lengkap': namaLengkap,
          'no_hp': noHp,
          'role': 'calonSiswa',
        });
      } catch (_) {
        // Profil sudah dibuat oleh trigger handle_new_user.
      }
    }

    return response;
  }

  /// Login
  static Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    return await SupabaseService.signIn(
      email: email,
      password: password,
    );
  }

  /// Logout
  static Future<void> logout() async {
    if (DemoSession.isActive) {
      await LocalAccountService.signOut();
      DemoSession.end();
      return;
    }
    await SupabaseService.signOut();
  }

  /// Reset password
  static Future<void> resetPassword(String email) async {
    await SupabaseService.resetPassword(email);
  }

  /// Get user role
  static Future<String> getUserRole(String userId) async {
    if (DemoSession.isActive) return DemoData.currentUser.role.name;

    final profile = await SupabaseService.getById('profiles', userId);
    return profile?['role'] ?? 'calonSiswa';
  }

  /// Profil lengkap user yang sedang login.
  static Future<AppUser?> getCurrentProfile() async {
    if (DemoSession.isActive) return DemoData.currentUser;

    final user = SupabaseService.currentUser;
    if (user == null) return null;

    final profile = await SupabaseService.getById('profiles', user.id);
    if (profile == null) return null;
    return AppUser.fromJson(profile);
  }

  /// Apakah user boleh mengakses panel admin.
  static Future<bool> isStaff() async {
    if (DemoSession.isActive) return false;

    final role = await getCurrentProfile();
    return role?.isAdmin == true || role?.isOperator == true;
  }

  /// Ubah password user yang sedang login.
  static Future<void> changePassword(String newPassword) async {
    final local = DemoSession.localUser;
    if (local != null) {
      await LocalAccountService.changePassword(local.email, newPassword);
      return;
    }
    if (DemoSession.isActive) return;

    await SupabaseService.client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }
}
