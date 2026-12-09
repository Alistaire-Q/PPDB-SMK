import 'package:ppdb_smk/core/models/pengumuman.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

class PengumumanService {
  static const _table = 'pengumuman';

  static Future<List<Pengumuman>> listPublished({int limit = 20}) async {
    if (DemoSession.isActive) {
      final items =
          DemoData.pengumuman.where((item) => item.isPublished).toList()
            ..sort((a, b) {
              final da = a.publishedAt ?? DateTime(2000);
              final db = b.publishedAt ?? DateTime(2000);
              return db.compareTo(da);
            });
      return items.take(limit).toList();
    }

    final data = await SupabaseService.client
        .from(_table)
        .select()
        .eq('status', 'dipublikasikan')
        .order('published_at', ascending: false)
        .limit(limit);
    return data.map(Pengumuman.fromJson).toList();
  }

  static Future<Pengumuman?> latest() async {
    final items = await listPublished(limit: 1);
    return items.isEmpty ? null : items.first;
  }

  static Future<List<Pengumuman>> listAll() async {
    if (DemoSession.isActive) {
      return List<Pengumuman>.from(DemoData.pengumuman)
        ..sort((a, b) {
          final da = a.createdAt ?? DateTime(2000);
          final db = b.createdAt ?? DateTime(2000);
          return db.compareTo(da);
        });
    }

    final data = await SupabaseService.client
        .from(_table)
        .select()
        .order('created_at', ascending: false);
    return data.map(Pengumuman.fromJson).toList();
  }

  static Future<void> create({
    required String judul,
    required String konten,
    String tipe = 'umum',
    String? periodeId,
    bool publish = false,
  }) async {
    if (DemoSession.isActive) {
      DemoData.pengumuman.insert(
        0,
        Pengumuman(
          id: 'demo-pengumuman-${DateTime.now().millisecondsSinceEpoch}',
          judul: judul,
          konten: konten,
          tipe: tipe,
          periodeId: periodeId,
          status: publish ? 'dipublikasikan' : 'draft',
          publishedAt: publish ? DateTime.now() : null,
          createdAt: DateTime.now(),
        ),
      );
      return;
    }

    await SupabaseService.client.from(_table).insert({
      'judul': judul,
      'konten': konten,
      'tipe': tipe,
      'periode_id': periodeId,
      'status': publish ? 'dipublikasikan' : 'draft',
      'published_at': publish ? DateTime.now().toIso8601String() : null,
      'created_by': SupabaseService.currentUser?.id,
    });
  }

  static Future<void> publish(String id) async {
    if (DemoSession.isActive) {
      final index = DemoData.pengumuman.indexWhere((item) => item.id == id);
      if (index >= 0) {
        final item = DemoData.pengumuman[index];
        DemoData.pengumuman[index] = Pengumuman(
          id: item.id,
          judul: item.judul,
          konten: item.konten,
          tipe: item.tipe,
          periodeId: item.periodeId,
          status: 'dipublikasikan',
          publishedAt: DateTime.now(),
          createdAt: item.createdAt,
        );
      }
      return;
    }

    await SupabaseService.client.from(_table).update({
      'status': 'dipublikasikan',
      'published_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  static Future<void> delete(String id) async {
    if (DemoSession.isActive) {
      DemoData.pengumuman.removeWhere((item) => item.id == id);
      return;
    }

    await SupabaseService.client.from(_table).delete().eq('id', id);
  }
}
