import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

/// Notifikasi dalam aplikasi (tabel `notifikasi`).
class NotifikasiService {
  static const _table = 'notifikasi';

  static Future<List<Map<String, dynamic>>> getMine({int limit = 50}) async {
    if (DemoSession.isActive) {
      // Akun baru belum punya notifikasi.
      if (DemoSession.localUser != null) return const [];
      final items = List<Map<String, dynamic>>.from(DemoData.notifikasi)
        ..sort((a, b) {
          final da = DateTime.tryParse(a['created_at'] as String? ?? '');
          final db = DateTime.tryParse(b['created_at'] as String? ?? '');
          return (db ?? DateTime(2000)).compareTo(da ?? DateTime(2000));
        });
      return items.take(limit).toList();
    }

    final user = SupabaseService.currentUser;
    if (user == null) return const [];
    return await SupabaseService.client
        .from(_table)
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(limit);
  }

  static Future<int> countUnread() async {
    if (DemoSession.isActive) {
      return DemoSession.localUser != null
          ? 0
          : DemoData.notifikasiBelumDibaca;
    }

    final user = SupabaseService.currentUser;
    if (user == null) return 0;
    final data = await SupabaseService.client
        .from(_table)
        .select('id')
        .eq('user_id', user.id)
        .eq('is_read', false);
    return data.length;
  }

  static Future<void> markRead(String id) async {
    if (DemoSession.isActive) {
      if (DemoSession.localUser != null) return;
      DemoData.tandaiNotifikasiDibaca(id);
      return;
    }

    await SupabaseService.client
        .from(_table)
        .update({'is_read': true}).eq('id', id);
  }

  static Future<void> markAllRead() async {
    if (DemoSession.isActive) {
      if (DemoSession.localUser != null) return;
      DemoData.tandaiSemuaNotifikasiDibaca();
      return;
    }

    final user = SupabaseService.currentUser;
    if (user == null) return;
    await SupabaseService.client
        .from(_table)
        .update({'is_read': true})
        .eq('user_id', user.id)
        .eq('is_read', false);
  }
}
