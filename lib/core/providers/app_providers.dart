import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/models/app_user.dart';
import 'package:ppdb_smk/core/models/daftar_ulang.dart';
import 'package:ppdb_smk/core/models/jurusan.dart';
import 'package:ppdb_smk/core/models/pendaftar.dart';
import 'package:ppdb_smk/core/models/pengumuman.dart';
import 'package:ppdb_smk/core/models/periode_ppdb.dart';
import 'package:ppdb_smk/core/models/statistik.dart';
import 'package:ppdb_smk/core/services/auth_service.dart';
import 'package:ppdb_smk/core/services/daftar_ulang_service.dart';
import 'package:ppdb_smk/core/services/dashboard_service.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/jurusan_service.dart';
import 'package:ppdb_smk/core/services/pendaftaran_service.dart';
import 'package:ppdb_smk/core/services/pengaturan_service.dart';
import 'package:ppdb_smk/core/services/notifikasi_service.dart';
import 'package:ppdb_smk/core/services/pengumuman_service.dart';
import 'package:ppdb_smk/core/services/periode_service.dart';
import 'package:ppdb_smk/core/services/seleksi_service.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';
import 'package:ppdb_smk/core/services/user_service.dart';

/// Memicu pembacaan ulang data saat pengguna masuk atau keluar dari demo.
final demoSessionProvider = StateProvider<bool>((ref) {
  void onChanged() => ref.controller.state = DemoSession.isActive;
  DemoSession.changes.addListener(onChanged);
  ref.onDispose(() => DemoSession.changes.removeListener(onChanged));
  return DemoSession.isActive;
});

/// Profil user yang sedang login.
final currentProfileProvider = FutureProvider<AppUser?>((ref) async {
  ref.watch(demoSessionProvider);
  ref.watch(authStateProvider);
  return AuthService.getCurrentProfile();
});

/// Pendaftaran milik user yang sedang login.
final currentPendaftarProvider = FutureProvider<Pendaftar?>((ref) async {
  ref.watch(demoSessionProvider);
  ref.watch(authStateProvider);
  return PendaftaranService.getCurrent();
});

/// Pendaftar realtime (untuk layar status).
final pendaftarRealtimeProvider = StreamProvider<Pendaftar?>((ref) {
  ref.watch(demoSessionProvider);
  if (DemoSession.isActive) {
    return Stream.value(
      DemoSession.localUser != null ? DemoData.localPendaftar : DemoData.pendaftar,
    );
  }

  final user = SupabaseService.currentUser;
  if (user == null) return Stream.value(null);

  return SupabaseService.client
      .from('pendaftar')
      .stream(primaryKey: ['id'])
      .eq('user_id', user.id)
      .map((rows) => rows.isEmpty ? null : Pendaftar.fromJson(rows.first));
});

/// Jurusan aktif + statistik kuota.
final jurusanListProvider = FutureProvider<List<Jurusan>>((ref) {
  ref.watch(demoSessionProvider);
  return JurusanService.getAll(onlyActive: true);
});

/// Semua jurusan (termasuk nonaktif) untuk admin.
final allJurusanProvider = FutureProvider<List<Jurusan>>((ref) {
  return JurusanService.getAll();
});

final jurusanByKodeProvider =
    FutureProvider.family<Jurusan?, String>((ref, kode) {
  return JurusanService.getByKode(kode);
});

final periodeAktifProvider = FutureProvider<PeriodePpdb?>((ref) {
  ref.watch(demoSessionProvider);
  return PeriodeService.getAktif();
});

final allPeriodeProvider = FutureProvider<List<PeriodePpdb>>((ref) {
  return PeriodeService.getAll();
});

final pengaturanProvider = FutureProvider<Map<String, String>>((ref) {
  return PengaturanService.getMap();
});

/// Hasil seleksi milik user + data jurusan diterima.
final hasilSayaProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final pendaftar = await ref.watch(currentPendaftarProvider.future);
  if (pendaftar?.id == null) return null;
  return SeleksiService.getMilikSaya(pendaftar!.id!);
});

final daftarUlangSayaProvider = FutureProvider<DaftarUlang?>((ref) async {
  final pendaftar = await ref.watch(currentPendaftarProvider.future);
  if (pendaftar?.id == null) return null;
  return DaftarUlangService.getForPendaftar(pendaftar!.id!);
});

final pengumumanListProvider = FutureProvider<List<Pengumuman>>((ref) {
  return PengumumanService.listPublished();
});

final pengumumanLatestProvider = FutureProvider<Pengumuman?>((ref) {
  return PengumumanService.latest();
});

final pengumumanAdminProvider = FutureProvider<List<Pengumuman>>((ref) {
  return PengumumanService.listAll();
});

/// ---------------------------------------------------------------------------
/// Admin
/// ---------------------------------------------------------------------------
final dashboardStatistikProvider = FutureProvider<DashboardStatistik>((ref) {
  return DashboardService.getStatistik();
});

final statistikHarianProvider =
    FutureProvider.family<List<StatistikHarian>, int>((ref, days) {
  return DashboardService.getHarian(days: days);
});

final recentPendaftarProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) {
  return DashboardService.getRecent();
});

/// Query daftar pendaftar admin.
class AdminPendaftarQuery {
  final String search;
  final StatusPendaftaran? status;
  final String? jurusanId;

  const AdminPendaftarQuery({
    this.search = '',
    this.status,
    this.jurusanId,
  });

  @override
  bool operator ==(Object other) {
    return other is AdminPendaftarQuery &&
        other.search == search &&
        other.status == status &&
        other.jurusanId == jurusanId;
  }

  @override
  int get hashCode => Object.hash(search, status, jurusanId);
}

final daftarPendaftarAdminProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, AdminPendaftarQuery>((ref, query) {
  return PendaftaranService.listForAdmin(
    search: query.search,
    status: query.status,
    jurusanId: query.jurusanId,
  );
});

final pendaftarDetailProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>?, String>((ref, id) {
  return PendaftaranService.getDetail(id);
});

final seleksiSummaryProvider = FutureProvider<Map<String, int>>((ref) {
  return SeleksiService.getSummary();
});

final hasilSeleksiAdminProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String?>((ref, status) {
  return SeleksiService.listForAdmin(statusDiterima: status);
});

final daftarUlangAdminProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String?>((ref, status) {
  return DaftarUlangService.listForAdmin(status: status);
});

/// Daftar semua user untuk manajemen pengguna.
final allUsersProvider = FutureProvider<List<AppUser>>((ref) {
  return UserService.getAll();
});

/// Notifikasi milik user yang sedang login.
final notifikasiProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  ref.watch(demoSessionProvider);
  ref.watch(authStateProvider);
  return NotifikasiService.getMine();
});

final notifikasiUnreadProvider = FutureProvider<int>((ref) {
  ref.watch(demoSessionProvider);
  ref.watch(authStateProvider);
  return NotifikasiService.countUnread();
});
