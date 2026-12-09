import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

/// Pengaturan PPDB disimpan sebagai key-value di tabel `pengaturan`.
class PengaturanService {
  static const _table = 'pengaturan';

  static Future<Map<String, String>> getMap() async {
    if (DemoSession.isActive)
      return Map<String, String>.from(DemoData.pengaturan);

    final data = await SupabaseService.client.from(_table).select('key,value');
    return {
      for (final row in data) row['key'] as String: row['value'] as String,
    };
  }

  static Future<void> set(String key, String value, {String? deskripsi}) async {
    if (DemoSession.isActive) {
      DemoData.pengaturan[key] = value;
      return;
    }

    await SupabaseService.client.from(_table).upsert({
      'key': key,
      'value': value,
      if (deskripsi != null) 'deskripsi': deskripsi,
    }, onConflict: 'key');
  }

  static Future<void> setMany(Map<String, String> values) async {
    if (DemoSession.isActive) {
      DemoData.pengaturan.addAll(values);
      return;
    }

    final rows =
        values.entries.map((e) => {'key': e.key, 'value': e.value}).toList();
    await SupabaseService.client.from(_table).upsert(rows, onConflict: 'key');
  }

  static int asInt(Map<String, String> map, String key, int fallback) {
    return int.tryParse(map[key] ?? '') ?? fallback;
  }

  static bool asBool(Map<String, String> map, String key, bool fallback) {
    final value = map[key];
    if (value == null) return fallback;
    return value == 'true' || value == '1';
  }
}
