import 'dart:typed_data';

import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/models/daftar_ulang.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/local_account_service.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

class DaftarUlangService {
  static const _table = 'daftar_ulang';

  static Future<DaftarUlang?> getForPendaftar(String pendaftarId) async {
    if (DemoSession.isActive) {
      if (DemoSession.localUser != null) {
        if (DemoData.localPendaftar?.id != pendaftarId) return null;
        return DemoData.buatDaftarUlangLokal();
      }
      if (DemoData.pendaftar?.id != pendaftarId) return null;
      return DemoData.daftarUlang;
    }

    final row = await SupabaseService.client
        .from(_table)
        .select()
        .eq('pendaftar_id', pendaftarId)
        .maybeSingle();
    return row == null ? null : DaftarUlang.fromJson(row);
  }

  static Future<List<Map<String, dynamic>>> listForAdmin({
    String? status,
  }) async {
    if (DemoSession.isActive) {
      final item = DemoData.daftarUlang;
      final pendaftar = DemoData.pendaftar;
      if (item == null || pendaftar == null) return const [];
      if (status != null && item.status.name != status) return const [];
      return [
        {
          ...item.toJson(),
          'pendaftar': {
            'id': pendaftar.id,
            'nama_lengkap': pendaftar.namaLengkap,
            'no_pendaftaran': pendaftar.noPendaftaran,
            'nisn': pendaftar.nisn,
            'status': pendaftar.status.name,
          },
        },
      ];
    }

    var query = SupabaseService.client.from(_table).select(
          '*, pendaftar:pendaftar_id(id,nama_lengkap,no_pendaftaran,nisn,status)',
        );
    if (status != null) query = query.eq('status', status);
    final data = await query.order('batas_waktu', ascending: true);
    return List<Map<String, dynamic>>.from(data);
  }

  /// Konfirmasi daftar ulang oleh calon siswa.
  static Future<void> konfirmasi({
    required String pendaftarId,
    String? catatan,
  }) async {
    if (DemoSession.isActive) {
      if (DemoSession.localUser != null) {
        final user = DemoSession.localUser!;
        final confirmed = DemoData.konfirmasiDaftarUlangLokal(catatan: catatan);
        final saved = DemoData.localPendaftar;
        if (saved != null) {
          await LocalAccountService.savePendaftar(user.id, saved.toJson());
          await LocalAccountService.saveStatusHistory(
            user.id,
            DemoData.statusHistoryLokal,
          );
        }
        await LocalAccountService.saveDaftarUlang(user.id, confirmed.toJson());
        return;
      }
      DemoData.konfirmasiDaftarUlang(catatan: catatan);
      return;
    }

    final existing = await getForPendaftar(pendaftarId);
    if (existing == null) {
      await SupabaseService.client.from(_table).insert({
        'pendaftar_id': pendaftarId,
        'konfirmasi': true,
        'status': StatusDaftarUlang.dikonfirmasi.name,
        'dikonfirmasi_at': DateTime.now().toIso8601String(),
        'catatan': catatan,
      });
    } else {
      await SupabaseService.client.from(_table).update({
        'konfirmasi': true,
        'status': StatusDaftarUlang.dikonfirmasi.name,
        'dikonfirmasi_at': DateTime.now().toIso8601String(),
        'catatan': catatan,
      }).eq('pendaftar_id', pendaftarId);
    }
  }

  static Future<String> uploadBukti({
    required String pendaftarId,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    if (DemoSession.isActive) {
      final path =
          'demo/bukti_daftar_ulang_${DateTime.now().millisecondsSinceEpoch}';
      if (DemoSession.localUser != null) {
        final existing = DemoData.buatDaftarUlangLokal();
        final updated = DaftarUlang(
          id: existing.id,
          pendaftarId: existing.pendaftarId,
          konfirmasi: existing.konfirmasi,
          batasWaktu: existing.batasWaktu,
          dikonfirmasiAt: existing.dikonfirmasiAt,
          status: existing.status,
          buktiPath: path,
          catatan: existing.catatan,
          createdAt: existing.createdAt,
          updatedAt: DateTime.now(),
        );
        DemoData.simpanDaftarUlangLokal(updated);
        await LocalAccountService.saveDaftarUlang(
          DemoSession.localUser!.id,
          updated.toJson(),
        );
        return path;
      }
      final existing = DemoData.daftarUlang;
      DemoData.daftarUlang = DaftarUlang(
        id: existing?.id ?? 'demo-daftar-ulang-1',
        pendaftarId: pendaftarId,
        konfirmasi: existing?.konfirmasi ?? false,
        batasWaktu: existing?.batasWaktu,
        dikonfirmasiAt: existing?.dikonfirmasiAt,
        status: existing?.status ?? StatusDaftarUlang.menunggu,
        buktiPath: path,
        catatan: existing?.catatan,
        createdAt: existing?.createdAt,
        updatedAt: DateTime.now(),
      );
      return path;
    }

    final user = SupabaseService.currentUser;
    if (user == null) throw Exception('Sesi login tidak ditemukan');

    final extension =
        fileName.contains('.') ? fileName.split('.').last.toLowerCase() : 'pdf';
    final path =
        '${user.id}/bukti_daftar_ulang_${DateTime.now().millisecondsSinceEpoch}.$extension';

    await SupabaseService.uploadBytes(
      bucket: AppConstants.bucketDokumen,
      path: path,
      bytes: bytes,
      contentType: mimeType,
    );

    await SupabaseService.client
        .from(_table)
        .update({'bukti_path': path}).eq('pendaftar_id', pendaftarId);

    return path;
  }

  static Future<void> finalisasi(String pendaftarId) async {
    if (DemoSession.isActive) {
      DemoData.ubahStatus(StatusPendaftaran.resmiDiterima);
      return;
    }

    await SupabaseService.client.from('pendaftar').update(
        {'status': StatusPendaftaran.resmiDiterima.name}).eq('id', pendaftarId);
  }

  static Future<void> gugurkan(String pendaftarId, {String? catatan}) async {
    if (DemoSession.isActive) {
      DemoData.ubahStatus(StatusPendaftaran.gugur);
      return;
    }

    await SupabaseService.client.from(_table).update({
      'status': StatusDaftarUlang.gugur.name,
      'catatan': catatan,
    }).eq('pendaftar_id', pendaftarId);
  }

  static Future<void> tandaiMenunggu(String pendaftarId) async {
    if (DemoSession.isActive) {
      DemoData.ubahStatus(StatusPendaftaran.daftarUlang);
      return;
    }

    await SupabaseService.client
        .from(_table)
        .update({'status': StatusDaftarUlang.menunggu.name}).eq(
            'pendaftar_id', pendaftarId);
  }
}
