import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/models/app_user.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

/// Manajemen pengguna (khusus admin/kepala sekolah).
class UserService {
  static const _table = 'profiles';

  static Future<List<AppUser>> getAll({String? role, String? search}) async {
    if (DemoSession.isActive) {
      return DemoData.users.where((user) {
        if (role != null && user.role.name != role) return false;
        if (search != null && search.trim().isNotEmpty) {
          final q = search.trim().toLowerCase();
          final nama = (user.namaLengkap ?? '').toLowerCase();
          if (!nama.contains(q) && !user.email.toLowerCase().contains(q)) {
            return false;
          }
        }
        return true;
      }).toList();
    }

    var query = SupabaseService.client.from(_table).select();

    if (role != null) query = query.eq('role', role);
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().replaceAll(',', ' ');
      query = query.or('nama_lengkap.ilike.%$q%,email.ilike.%$q%');
    }

    final data = await query.order('created_at', ascending: false);
    return data.map(AppUser.fromJson).toList();
  }

  static Future<void> updateRole(String userId, UserRole role) async {
    if (DemoSession.isActive) return;

    await SupabaseService.client
        .from(_table)
        .update({'role': role.name}).eq('id', userId);
  }

  static Future<void> updateProfile({
    required String userId,
    String? namaLengkap,
    String? noHp,
  }) async {
    if (DemoSession.isActive) return;

    await SupabaseService.client.from(_table).update({
      if (namaLengkap != null) 'nama_lengkap': namaLengkap,
      if (noHp != null) 'no_hp': noHp,
    }).eq('id', userId);
  }

  /// Ringkasan jumlah user per role.
  static Future<Map<UserRole, int>> countByRole() async {
    if (DemoSession.isActive) {
      final result = <UserRole, int>{};
      for (final user in DemoData.users) {
        result[user.role] = (result[user.role] ?? 0) + 1;
      }
      return result;
    }

    final data = await SupabaseService.client.from(_table).select('role');
    final result = <UserRole, int>{};
    for (final row in data) {
      final role = UserRole.values.firstWhere(
        (e) => e.name == row['role'],
        orElse: () => UserRole.calonSiswa,
      );
      result[role] = (result[role] ?? 0) + 1;
    }
    return result;
  }
}
