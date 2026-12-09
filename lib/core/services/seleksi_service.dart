import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/models/hasil_seleksi.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

class SeleksiService {
  static Future<Map<String, dynamic>> _invoke(String action) async {
    if (DemoSession.isActive) {
      return {
        'message': 'Simulasi seleksi "$action" berhasil pada mode demo.',
        'processed': DemoData.pendaftar == null ? 0 : 1,
      };
    }

    final response = await SupabaseService.invokeFunction(
      'seleksi',
      body: {'action': action},
    );

    final data = response.data;
    if (response.status >= 400) {
      final message = data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Proses seleksi gagal (${response.status})';
      throw Exception(message);
    }
    return Map<String, dynamic>.from(data as Map);
  }

  static Future<Map<String, dynamic>> hitung() => _invoke('hitung');
  static Future<Map<String, dynamic>> approve() => _invoke('approve');
  static Future<Map<String, dynamic>> publish() => _invoke('publish');
  static Future<Map<String, dynamic>> reset() => _invoke('reset');

  static Future<HasilSeleksi?> getForPendaftar(String pendaftarId) async {
    if (DemoSession.isActive) {
      if (DemoData.pendaftar?.id != pendaftarId) return null;
      return DemoData.hasilSeleksi;
    }

    final row = await SupabaseService.client
        .from('hasil_seleksi')
        .select()
        .eq('pendaftar_id', pendaftarId)
        .maybeSingle();
    return row == null ? null : HasilSeleksi.fromJson(row);
  }

  /// Hasil seleksi milik user yang sedang login (hanya yang sudah diumumkan
  /// terlihat oleh RLS).
  static Future<Map<String, dynamic>?> getMilikSaya(String pendaftarId) async {
    if (DemoSession.isActive) {
      final data = DemoSession.localUser != null
          ? DemoData.localPendaftar
          : DemoData.pendaftar;
      if (data?.id != pendaftarId) return null;

      // Akun lokal baru melihat surat hasil setelah simulasi mencapai tahap
      // pengumuman. Pratinjau operator tetap memakai data contoh.
      if (DemoSession.localUser != null) {
        final announced = data!.status == StatusPendaftaran.diterima ||
            data.status == StatusPendaftaran.daftarUlang ||
            data.status == StatusPendaftaran.resmiDiterima;
        if (!announced) return null;
        final jurusan = DemoData.jurusanById(data.jurusan1Id);
        return {
          ...DemoData.hasilMap,
          'pendaftar_id': pendaftarId,
          'jurusan_diterima_id': data.jurusan1Id,
          'jurusan': jurusan == null
              ? null
              : {
                  'id': jurusan.id,
                  'kode': jurusan.kode,
                  'nama': jurusan.nama,
                },
        };
      }
      return DemoData.hasilMap;
    }

    return await SupabaseService.client
        .from('hasil_seleksi')
        .select('*, jurusan:jurusan_diterima_id(kode,nama)')
        .eq('pendaftar_id', pendaftarId)
        .maybeSingle();
  }

  /// Daftar hasil seleksi untuk admin.
  static Future<List<Map<String, dynamic>>> listForAdmin({
    String? statusDiterima,
    String? jurusanId,
    int limit = 300,
  }) async {
    if (DemoSession.isActive) {
      final hasil = DemoData.hasilMap;
      if (statusDiterima != null &&
          hasil['status_diterima'] != statusDiterima) {
        return const [];
      }
      if (jurusanId != null && hasil['jurusan_diterima_id'] != jurusanId) {
        return const [];
      }
      final pendaftar = DemoData.pendaftar;
      return [
        {
          ...hasil,
          'pendaftar': pendaftar == null
              ? null
              : {
                  'id': pendaftar.id,
                  'nama_lengkap': pendaftar.namaLengkap,
                  'no_pendaftaran': pendaftar.noPendaftaran,
                  'nisn': pendaftar.nisn,
                  'jalur_seleksi': pendaftar.jalurSeleksi.name,
                  'nilai_rata_rata': pendaftar.nilaiRataRata,
                  'jurusan_1_id': pendaftar.jurusan1Id,
                  'jurusan_2_id': pendaftar.jurusan2Id,
                  'status': pendaftar.status.name,
                },
        },
      ].take(limit).toList();
    }

    var query = SupabaseService.client.from('hasil_seleksi').select(
          '*, '
          'pendaftar:pendaftar_id(id,nama_lengkap,no_pendaftaran,nisn,jalur_seleksi,'
          'nilai_rata_rata,jurusan_1_id,jurusan_2_id,status), '
          'jurusan:jurusan_diterima_id(id,kode,nama)',
        );

    if (statusDiterima != null) {
      query = query.eq('status_diterima', statusDiterima);
    }
    if (jurusanId != null) {
      query = query.eq('jurusan_diterima_id', jurusanId);
    }

    final data = await query.order('skor_akhir', ascending: false).limit(limit);
    return List<Map<String, dynamic>>.from(data);
  }

  /// Ringkasan hasil seleksi per status.
  static Future<Map<String, int>> getSummary() async {
    if (DemoSession.isActive) {
      final status = DemoData.hasilMap['status_diterima'] as String?;
      return {
        'diterima': status == 'diterima' ? 1 : 0,
        'tidakDiterima': status == 'tidak_diterima' ? 1 : 0,
        'cadangan': status == 'cadangan' ? 1 : 0,
      };
    }

    final data = await SupabaseService.client
        .from('hasil_seleksi')
        .select('status_diterima');

    final result = <String, int>{
      'diterima': 0,
      'tidakDiterima': 0,
      'cadangan': 0,
    };
    for (final row in data) {
      final key = row['status_diterima'] as String? ?? 'cadangan';
      result[key] = (result[key] ?? 0) + 1;
    }
    return result;
  }

  static Future<bool> isPublished() async {
    if (DemoSession.isActive) return true;

    final row = await SupabaseService.client
        .from('hasil_seleksi')
        .select('id')
        .not('diumumkan_at', 'is', null)
        .limit(1)
        .maybeSingle();
    return row != null;
  }
}
