import 'package:ppdb_smk/core/models/jurusan.dart';
import 'package:ppdb_smk/core/models/statistik.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/jurusan_service.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

class DashboardService {
  static Future<DashboardStatistik> getStatistik() async {
    if (DemoSession.isActive) return DemoData.statistik;

    final row = await SupabaseService.client
        .from('v_dashboard_statistik')
        .select()
        .maybeSingle();
    if (row == null) return DashboardStatistik.empty;
    return DashboardStatistik.fromJson(row);
  }

  static Future<List<StatistikHarian>> getHarian({int days = 7}) async {
    if (DemoSession.isActive) {
      final items = DemoData.statistikHarian;
      return days >= items.length ? items : items.sublist(items.length - days);
    }

    final data = await SupabaseService.rpc(
      'statistik_harian',
      params: {'p_days': days},
    );
    if (data is! List) return const [];
    return data
        .map((row) => StatistikHarian.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  static Future<List<Jurusan>> getJurusan() {
    return JurusanService.getAll(onlyActive: true);
  }

  static Future<List<Map<String, dynamic>>> getRecent({int limit = 5}) async {
    if (DemoSession.isActive) {
      final rows = DemoData.ringkasanPendaftar.map((row) {
        return {
          'id': row['id'],
          'nama_lengkap': row['nama_lengkap'],
          'no_pendaftaran': row['no_pendaftaran'],
          'status': row['status'],
          'jalur_seleksi': row['jalur_seleksi'],
          'created_at': row['created_at'],
          'jurusan_1': row['jurusan_1'],
        };
      }).toList();
      return rows.take(limit).toList();
    }

    final data = await SupabaseService.client
        .from('pendaftar')
        .select(
          'id,nama_lengkap,no_pendaftaran,status,jalur_seleksi,created_at,'
          'jurusan_1:jurusan_1_id(kode,nama)',
        )
        .order('created_at', ascending: false)
        .limit(limit);
    return List<Map<String, dynamic>>.from(data);
  }
}
