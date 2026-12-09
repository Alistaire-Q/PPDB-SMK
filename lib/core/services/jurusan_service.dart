import 'package:ppdb_smk/core/models/jurusan.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

/// Operasi data jurusan/kompetensi keahlian.
class JurusanService {
  static const _table = 'jurusan';

  /// Semua jurusan beserta statistik kuota (view).
  static Future<List<Jurusan>> getAll({bool onlyActive = false}) async {
    if (DemoSession.isActive) {
      return DemoData.jurusan
          .where((item) => !onlyActive || item.aktif)
          .toList()
        ..sort((a, b) => a.urutan.compareTo(b.urutan));
    }

    var query = SupabaseService.client.from('v_jurusan_statistik').select();

    if (onlyActive) query = query.eq('aktif', true);

    final data = await query.order('urutan', ascending: true);
    return data.map(Jurusan.fromJson).toList();
  }

  static Future<Jurusan?> getById(String id) async {
    if (DemoSession.isActive) return DemoData.jurusanById(id);

    final row = await SupabaseService.client
        .from('v_jurusan_statistik')
        .select()
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : Jurusan.fromJson(row);
  }

  static Future<Jurusan?> getByKode(String kode) async {
    if (DemoSession.isActive) return DemoData.jurusanByKode(kode);

    final row = await SupabaseService.client
        .from('v_jurusan_statistik')
        .select()
        .eq('kode', kode)
        .maybeSingle();
    return row == null ? null : Jurusan.fromJson(row);
  }

  static Future<void> update({
    required String id,
    int? kuota,
    bool? aktif,
    String? nama,
    String? deskripsi,
  }) async {
    if (DemoSession.isActive) return;

    await SupabaseService.client.from(_table).update({
      if (kuota != null) 'kuota': kuota,
      if (aktif != null) 'aktif': aktif,
      if (nama != null) 'nama': nama,
      if (deskripsi != null) 'deskripsi': deskripsi,
    }).eq('id', id);
  }

  static Future<void> create({
    required String kode,
    required String nama,
    required int kuota,
    String? deskripsi,
    int urutan = 0,
  }) async {
    if (DemoSession.isActive) return;

    await SupabaseService.client.from(_table).insert({
      'kode': kode,
      'nama': nama,
      'kuota': kuota,
      'deskripsi': deskripsi,
      'urutan': urutan,
    });
  }
}
