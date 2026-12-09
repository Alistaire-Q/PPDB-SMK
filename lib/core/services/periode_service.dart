import 'package:ppdb_smk/core/models/periode_ppdb.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

class PeriodeService {
  static const _table = 'periode_ppdb';

  static Future<List<PeriodePpdb>> getAll() async {
    if (DemoSession.isActive) {
      return List<PeriodePpdb>.from(DemoData.periode)
        ..sort((a, b) {
          final byTahun = b.tahunAjaran.compareTo(a.tahunAjaran);
          return byTahun != 0 ? byTahun : a.gelombang.compareTo(b.gelombang);
        });
    }

    final data = await SupabaseService.client
        .from(_table)
        .select()
        .order('tahun_ajaran', ascending: false)
        .order('gelombang', ascending: true);
    return data.map(PeriodePpdb.fromJson).toList();
  }

  /// Periode aktif dengan gelombang terkecil.
  static Future<PeriodePpdb?> getAktif() async {
    if (DemoSession.isActive) {
      for (final item in DemoData.periode) {
        if (item.aktif) return item;
      }
      return null;
    }

    final row = await SupabaseService.client
        .from(_table)
        .select()
        .eq('aktif', true)
        .order('gelombang', ascending: true)
        .limit(1)
        .maybeSingle();
    return row == null ? null : PeriodePpdb.fromJson(row);
  }

  static Future<void> save({
    String? id,
    required String tahunAjaran,
    required DateTime tanggalBuka,
    required DateTime tanggalTutup,
    required int gelombang,
    bool aktif = false,
    String? keterangan,
  }) async {
    if (DemoSession.isActive) return;

    final data = {
      'tahun_ajaran': tahunAjaran,
      'tanggal_buka': tanggalBuka.toIso8601String(),
      'tanggal_tutup': tanggalTutup.toIso8601String(),
      'gelombang': gelombang,
      'aktif': aktif,
      'keterangan': keterangan,
    };

    if (id == null) {
      await SupabaseService.client.from(_table).insert(data);
    } else {
      await SupabaseService.client.from(_table).update(data).eq('id', id);
    }
  }

  static Future<void> setAktif(String id, {bool aktif = true}) async {
    if (DemoSession.isActive) return;

    if (aktif) {
      // Hanya satu gelombang yang aktif pada satu waktu.
      await SupabaseService.client
          .from(_table)
          .update({'aktif': false}).neq('id', id);
    }
    await SupabaseService.client
        .from(_table)
        .update({'aktif': aktif}).eq('id', id);
  }
}
