import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/models/pendaftar.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/local_account_service.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';

/// Operasi CRUD pendaftar + alur verifikasi admin.
class PendaftaranService {
  static const _table = 'pendaftar';

  /// Pendaftar milik user yang sedang login.
  static Future<Pendaftar?> getCurrent() async {
    if (DemoSession.isActive) {
      return DemoSession.localUser != null
          ? DemoData.localPendaftar
          : DemoData.pendaftar;
    }

    final user = SupabaseService.currentUser;
    if (user == null) return null;

    final row = await SupabaseService.client
        .from(_table)
        .select()
        .eq('user_id', user.id)
        .maybeSingle();

    return row == null ? null : Pendaftar.fromJson(row);
  }

  /// Simpan draft (insert jika belum ada, update jika sudah).
  static Future<Pendaftar> saveDraft(Pendaftar pendaftar) async {
    if (DemoSession.isActive) {
      final saved = DemoSession.localUser != null
          ? DemoData.simpanPendaftarLokal(pendaftar)
          : DemoData.simpanPendaftar(pendaftar);
      final user = DemoSession.localUser;
      if (user != null) {
        // Simpan di perangkat agar formulir tidak hilang saat halaman
        // dimuat ulang.
        await LocalAccountService.savePendaftar(user.id, saved.toJson());
      }
      return saved;
    }

    final user = SupabaseService.currentUser;
    if (user == null) {
      throw Exception('Sesi login tidak ditemukan');
    }

    final existing = await getCurrent();
    final data = pendaftar.toJson();
    data['user_id'] = user.id;
    data.remove('id');

    final Map<String, dynamic> row;
    if (existing?.id == null) {
      row = await SupabaseService.client
          .from(_table)
          .insert(data)
          .select()
          .single();
    } else {
      row = await SupabaseService.client
          .from(_table)
          .update(data)
          .eq('id', existing!.id!)
          .select()
          .single();
    }

    return Pendaftar.fromJson(row);
  }

  /// Submit pendaftaran (status draft -> submitted).
  static Future<Pendaftar> submit(Pendaftar pendaftar) async {
    final saved = await saveDraft(
      pendaftar.copyWith(status: StatusPendaftaran.submitted),
    );
    return saved;
  }

  /// Simpan revisi oleh calon siswa.
  static Future<Pendaftar> saveRevisi(Pendaftar pendaftar) async {
    return saveDraft(
      pendaftar.copyWith(status: StatusPendaftaran.submitted),
    );
  }

  /// Jeda simulasi lembar disposisi: satu tahap setiap 30 detik.
  static const Duration statusSimulationInterval = Duration(seconds: 30);

  /// Tahap berikutnya untuk simulasi lokal.
  static StatusPendaftaran? nextSimulatedStatus(StatusPendaftaran status) {
    return switch (status) {
      StatusPendaftaran.draft ||
      StatusPendaftaran.submitted =>
        StatusPendaftaran.verifikasi,
      StatusPendaftaran.verifikasi ||
      StatusPendaftaran.revisi =>
        StatusPendaftaran.seleksi,
      StatusPendaftaran.terverifikasi ||
      StatusPendaftaran.seleksi =>
        StatusPendaftaran.diterima,
      StatusPendaftaran.diterima ||
      StatusPendaftaran.cadangan =>
        StatusPendaftaran.daftarUlang,
      StatusPendaftaran.daftarUlang => StatusPendaftaran.resmiDiterima,
      StatusPendaftaran.tidakDiterima ||
      StatusPendaftaran.resmiDiterima ||
      StatusPendaftaran.gugur =>
        null,
    };
  }

  static String? _catatanSimulasi(StatusPendaftaran status) {
    return switch (status) {
      StatusPendaftaran.verifikasi => 'Berkas sedang diperiksa panitia PPDB.',
      StatusPendaftaran.seleksi =>
        'Peserta masuk proses perhitungan skor seleksi.',
      StatusPendaftaran.diterima =>
        'Dinyatakan diterima. Silakan lanjutkan daftar ulang.',
      StatusPendaftaran.daftarUlang => 'Daftar ulang sedang diproses.',
      StatusPendaftaran.resmiDiterima =>
        'Pendaftaran selesai. Selamat bergabung!',
      _ => null,
    };
  }

  /// Majukan status satu tahap untuk menguji alur lembar disposisi.
  ///
  /// Hanya aktif di mode lokal/pratinjau. Status akun produksi tetap diubah
  /// oleh panitia melalui backend.
  static Future<bool> advanceSimulatedStatus() async {
    if (!DemoSession.isActive) return false;
    final current = DemoSession.localUser != null
        ? DemoData.localPendaftar
        : DemoData.pendaftar;
    if (current == null) return false;

    final next = nextSimulatedStatus(current.status);
    if (next == null) return false;

    final catatan = _catatanSimulasi(next);
    final updated = current.copyWith(status: next);

    if (DemoSession.localUser != null) {
      final saved = DemoData.simpanPendaftarLokal(updated);
      DemoData.tambahStatusHistoryLokal(next, catatan: catatan);
      final user = DemoSession.localUser!;
      await LocalAccountService.savePendaftar(user.id, saved.toJson());
      await LocalAccountService.saveStatusHistory(
        user.id,
        DemoData.statusHistoryLokal,
      );
    } else {
      DemoData.ubahStatus(next);
      DemoData.tambahStatusHistoryDemo(next, catatan: catatan);
    }
    return true;
  }

  /// Daftar pendaftar untuk admin/operator.
  static Future<List<Map<String, dynamic>>> listForAdmin({
    String? search,
    StatusPendaftaran? status,
    String? jurusanId,
    String? jalur,
    int limit = 100,
    int offset = 0,
  }) async {
    if (DemoSession.isActive) {
      return DemoData.ringkasanPendaftar
          .where((row) {
            if (status != null && row['status'] != status.name) return false;
            if (jurusanId != null && row['jurusan_1_id'] != jurusanId) {
              return false;
            }
            if (jalur != null && row['jalur_seleksi'] != jalur) return false;
            if (search != null && search.trim().isNotEmpty) {
              final q = search.trim().toLowerCase();
              final nama = (row['nama_lengkap'] as String? ?? '').toLowerCase();
              final nisn = (row['nisn'] as String? ?? '').toLowerCase();
              final no = (row['no_pendaftaran'] as String? ?? '').toLowerCase();
              if (!nama.contains(q) && !nisn.contains(q) && !no.contains(q)) {
                return false;
              }
            }
            return true;
          })
          .skip(offset)
          .take(limit)
          .toList();
    }

    var query = SupabaseService.client.from(_table).select(
          '*, '
          'jurusan_1:jurusan_1_id(id,kode,nama), '
          'jurusan_2:jurusan_2_id(id,kode,nama), '
          'hasil:hasil_seleksi(status_diterima,skor_akhir,peringkat,jurusan_diterima_id)',
        );

    if (status != null) {
      query = query.eq('status', status.name);
    }
    if (jurusanId != null) {
      query = query.eq('jurusan_1_id', jurusanId);
    }
    if (jalur != null) {
      query = query.eq('jalur_seleksi', jalur);
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().replaceAll(',', ' ');
      query = query.or(
        'nama_lengkap.ilike.%$q%,nisn.ilike.%$q%,no_pendaftaran.ilike.%$q%',
      );
    }

    final data = await query
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);

    return List<Map<String, dynamic>>.from(data);
  }

  /// Detail satu pendaftar lengkap dengan dokumen dan hasil seleksi.
  static Future<Map<String, dynamic>?> getDetail(String id) async {
    if (DemoSession.isActive) {
      if (DemoSession.localUser != null) {
        return DemoData.localPendaftar?.id == id
            ? DemoData.localDetailMap
            : null;
      }
      if (DemoData.pendaftar?.id != id) return null;
      return DemoData.detailMap;
    }

    final row = await SupabaseService.client
        .from(_table)
        .select(
          '*, '
          'jurusan_1:jurusan_1_id(id,kode,nama), '
          'jurusan_2:jurusan_2_id(id,kode,nama), '
          'dokumen(*), '
          'hasil:hasil_seleksi(*), '
          'daftar_ulang(*), '
          'status_history(*)',
        )
        .eq('id', id)
        .maybeSingle();

    return row;
  }

  static Future<void> updateStatus(
    String pendaftarId,
    StatusPendaftaran status, {
    String? catatan,
  }) async {
    if (DemoSession.isActive) {
      DemoData.ubahStatus(status);
      return;
    }

    await SupabaseService.client.from(_table).update({
      'status': status.name,
      if (catatan != null) 'catatan': catatan,
    }).eq('id', pendaftarId);
  }

  static Future<void> verifikasiBerkas(
    String pendaftarId, {
    required bool diterima,
    String? catatan,
  }) async {
    await updateStatus(
      pendaftarId,
      diterima ? StatusPendaftaran.terverifikasi : StatusPendaftaran.revisi,
      catatan: catatan,
    );
  }

  /// Hitung jumlah per status (untuk badge/filter).
  static Future<Map<StatusPendaftaran, int>> countByStatus() async {
    if (DemoSession.isActive) {
      final result = <StatusPendaftaran, int>{};
      final data = DemoSession.localUser != null
          ? DemoData.localPendaftar
          : DemoData.pendaftar;
      if (data != null) result[data.status] = 1;
      return result;
    }

    final data = await SupabaseService.client.from(_table).select('status');
    final result = <StatusPendaftaran, int>{};
    for (final row in data) {
      final status = StatusPendaftaran.values.firstWhere(
        (e) => e.name == row['status'],
        orElse: () => StatusPendaftaran.draft,
      );
      result[status] = (result[status] ?? 0) + 1;
    }
    return result;
  }
}
