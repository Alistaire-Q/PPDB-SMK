import 'package:flutter_test/flutter_test.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/models/app_user.dart';
import 'package:ppdb_smk/core/services/daftar_ulang_service.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/local_account_service.dart';
import 'package:ppdb_smk/core/services/pendaftaran_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DemoSession.end();
  });
  tearDown(DemoSession.end);

  test('tahapan simulasi akun lokal berurutan sampai selesai', () {
    expect(
      PendaftaranService.nextSimulatedStatus(StatusPendaftaran.submitted),
      StatusPendaftaran.verifikasi,
    );
    expect(
      PendaftaranService.nextSimulatedStatus(StatusPendaftaran.verifikasi),
      StatusPendaftaran.seleksi,
    );
    expect(
      PendaftaranService.nextSimulatedStatus(StatusPendaftaran.seleksi),
      StatusPendaftaran.diterima,
    );
    expect(
      PendaftaranService.nextSimulatedStatus(StatusPendaftaran.diterima),
      StatusPendaftaran.daftarUlang,
    );
    expect(
      PendaftaranService.nextSimulatedStatus(StatusPendaftaran.daftarUlang),
      StatusPendaftaran.resmiDiterima,
    );
    expect(
      PendaftaranService.nextSimulatedStatus(StatusPendaftaran.resmiDiterima),
      isNull,
    );
  });

  test('advance memperbarui status dan riwayat akun lokal', () async {
    DemoSession.startAsUser(const AppUser(
      id: 'local-test-user',
      email: 'tes@example.com',
      namaLengkap: 'Peserta Tes',
    ));
    DemoData.simpanPendaftarLokal(
      DemoData.pendaftar!.copyWith(status: StatusPendaftaran.submitted),
    );

    final advanced = await PendaftaranService.advanceSimulatedStatus();

    expect(advanced, isTrue);
    expect(DemoData.localPendaftar!.status, StatusPendaftaran.verifikasi);
    expect(DemoData.statusHistoryLokal, hasLength(1));
    expect(
      DemoData.statusHistoryLokal.single['status'],
      StatusPendaftaran.verifikasi.name,
    );
  });

  test('konfirmasi daftar ulang lokal menetapkan status resmi diterima',
      () async {
    DemoSession.startAsUser(const AppUser(
      id: 'local-test-user-2',
      email: 'tes2@example.com',
      namaLengkap: 'Peserta Tes 2',
    ));
    DemoData.simpanPendaftarLokal(
      DemoData.pendaftar!.copyWith(status: StatusPendaftaran.diterima),
    );
    final pendaftarId = DemoData.localPendaftar!.id!;

    final awal = await DaftarUlangService.getForPendaftar(pendaftarId);
    expect(awal, isNotNull);
    expect(awal!.status, StatusDaftarUlang.menunggu);

    await DaftarUlangService.konfirmasi(pendaftarId: pendaftarId);

    expect(DemoData.localPendaftar!.status, StatusPendaftaran.resmiDiterima);
    expect(DemoData.daftarUlangLokal!.isDikonfirmasi, isTrue);
    expect(
      DemoData.statusHistoryLokal.last['status'],
      StatusPendaftaran.resmiDiterima.name,
    );

    final tersimpan =
        await LocalAccountService.loadPendaftar('local-test-user-2');
    expect(tersimpan?['status'], StatusPendaftaran.resmiDiterima.name);
    expect(
      await LocalAccountService.loadDaftarUlang('local-test-user-2'),
      isNotNull,
    );
  });
}
