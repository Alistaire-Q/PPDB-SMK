import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/pendaftar.dart';
import 'package:ppdb_smk/core/models/status_history.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/pendaftaran_service.dart';
import 'package:ppdb_smk/shared/widgets/empty_state.dart';
import 'package:ppdb_smk/shared/widgets/ink_paper.dart';
import 'package:ppdb_smk/shared/widgets/status_badge.dart';

class StatusScreen extends ConsumerStatefulWidget {
  const StatusScreen({super.key});

  @override
  ConsumerState<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends ConsumerState<StatusScreen> {
  Timer? _simulationTimer;
  bool _advancing = false;

  @override
  void initState() {
    super.initState();
    if (DemoSession.isActive) {
      _simulationTimer = Timer.periodic(
        PendaftaranService.statusSimulationInterval,
        (_) => _advanceSimulation(),
      );
    }
  }

  Future<void> _advanceSimulation() async {
    if (_advancing) return;
    _advancing = true;
    final id = ref.read(currentPendaftarProvider).valueOrNull?.id ??
        ref.read(pendaftarRealtimeProvider).valueOrNull?.id;
    final advanced = await PendaftaranService.advanceSimulatedStatus();
    _advancing = false;
    if (!mounted) return;
    if (!advanced) {
      _simulationTimer?.cancel();
      _simulationTimer = null;
      return;
    }
    ref.invalidate(currentPendaftarProvider);
    ref.invalidate(pendaftarRealtimeProvider);
    ref.invalidate(hasilSayaProvider);
    if (id != null) {
      ref.invalidate(pendaftarDetailProvider(id));
    }
  }

  @override
  void dispose() {
    _simulationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final realtime = ref.watch(pendaftarRealtimeProvider);
    final current = ref.watch(currentPendaftarProvider);
    final pendaftar = realtime.valueOrNull ?? current.valueOrNull;

    if (realtime.isLoading && current.isLoading) {
      return const Scaffold(
          body: LoadingMessage(message: 'Memuat lembar disposisi...'));
    }
    if (pendaftar == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Status Pendaftaran')),
        body: EmptyState(
          icon: Icons.assignment_outlined,
          title: 'Belum Ada Pendaftaran',
          subtitle:
              'Isi formulir terlebih dahulu untuk mendapatkan nomor pendaftaran dan lembar disposisi.',
          actionLabel: 'Isi Formulir Pendaftaran',
          onAction: () => context.go(AppRoutes.pendaftaran),
        ),
      );
    }

    final detailAsync = ref.watch(pendaftarDetailProvider(pendaftar.id ?? ''));
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(currentPendaftarProvider);
          ref.invalidate(pendaftarDetailProvider(pendaftar.id ?? ''));
          await ref.read(currentPendaftarProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            InkHeader(
              eyebrow: 'LEMBAR DISPOSISI BERKAS',
              title: 'Perjalanan Pendaftaran',
              subtitle:
                  '${pendaftar.noPendaftaran ?? 'Draft'} / ${pendaftar.namaLengkap}',
              trailing: IconButton(
                tooltip: 'Muat ulang status',
                color: AppColors.onInk,
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  ref.invalidate(currentPendaftarProvider);
                  ref.invalidate(pendaftarDetailProvider(pendaftar.id ?? ''));
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (DemoSession.isActive &&
                      pendaftar.status != StatusPendaftaran.resmiDiterima) ...[
                    _SimulationNotice(
                      onAdvance: () => _advanceSimulation(),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (pendaftar.status == StatusPendaftaran.resmiDiterima) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                            color: AppColors.success.withOpacity(0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.verified, color: AppColors.success),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Seluruh tahap selesai. Anda resmi menjadi '
                              'peserta didik baru SMK Nusantara 1.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _DispositionSheet(
                    pendaftar: pendaftar,
                    detailAsync: detailAsync,
                  ),
                  if (detailAsync.hasError)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'Waktu perubahan status belum dapat dimuat. Tarik halaman untuk mencoba lagi.',
                        style: TextStyle(color: AppColors.error, fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (pendaftar.catatan?.isNotEmpty == true)
                    PaperCard(
                      margin: EdgeInsets.zero,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.sticky_note_2_outlined,
                              color: AppColors.accentDark),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Catatan panitia',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                Text(pendaftar.catatan!,
                                    style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => context.push(AppRoutes.kartuPendaftaran),
                      icon: const Icon(Icons.badge_outlined),
                      label: const Text('Lihat Kartu Pendaftaran'),
                    ),
                  ),
                  if (pendaftar.status == StatusPendaftaran.revisi) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => context.go(AppRoutes.pendaftaran),
                        icon: const Icon(Icons.edit_document),
                        label: const Text('Perbaiki Berkas'),
                      ),
                    ),
                  ],
                  if (_canRegisterAgain(pendaftar.status)) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => context.push(AppRoutes.daftarUlang),
                        icon: const Icon(Icons.how_to_reg),
                        label: const Text('Lanjutkan Daftar Ulang'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _canRegisterAgain(StatusPendaftaran status) {
    return status == StatusPendaftaran.diterima ||
        status == StatusPendaftaran.cadangan ||
        status == StatusPendaftaran.daftarUlang;
  }
}

class _SimulationNotice extends StatelessWidget {
  const _SimulationNotice({required this.onAdvance});

  final VoidCallback onAdvance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        border: Border.all(color: AppColors.accent),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        children: [
          const Icon(Icons.science_outlined, color: AppColors.accentDark),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Simulasi status: tahap berganti otomatis setiap 30 detik '
              'agar alur berikutnya dapat diuji.',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: onAdvance,
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
  }
}

class _DispositionSheet extends StatelessWidget {
  const _DispositionSheet({required this.pendaftar, required this.detailAsync});

  final Pendaftar pendaftar;
  final AsyncValue<Map<String, dynamic>?> detailAsync;

  @override
  Widget build(BuildContext context) {
    final histories = detailAsync.valueOrNull?['status_history'];
    final list = histories is List
        ? histories
            .map((e) => StatusHistory.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <StatusHistory>[];
    final stages = [
      (label: 'Dikirim', statuses: [StatusPendaftaran.submitted]),
      (
        label: 'Verifikasi berkas',
        statuses: [StatusPendaftaran.verifikasi, StatusPendaftaran.revisi]
      ),
      (
        label: 'Seleksi dan peringkat',
        statuses: [StatusPendaftaran.terverifikasi, StatusPendaftaran.seleksi]
      ),
      (
        label: 'Pengumuman',
        statuses: [
          StatusPendaftaran.diterima,
          StatusPendaftaran.tidakDiterima,
          StatusPendaftaran.cadangan
        ]
      ),
      (
        label: 'Daftar ulang',
        statuses: [
          StatusPendaftaran.daftarUlang,
          StatusPendaftaran.resmiDiterima,
          StatusPendaftaran.gugur
        ]
      ),
    ];
    final currentStage = _stageIndex(pendaftar.status);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.divider),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
            ),
            child: const Row(
              children: [
                Expanded(flex: 3, child: Text('TAHAP', style: _headerStyle)),
                Expanded(flex: 2, child: Text('WAKTU', style: _headerStyle)),
                Expanded(child: Text('PARAF', style: _headerStyle)),
              ],
            ),
          ),
          for (var index = 0; index < stages.length; index++)
            _StageRow(
              number: index + 1,
              title: stages[index].label,
              state: index < currentStage
                  ? _StageState.done
                  : index == currentStage
                      ? _StageState.current
                      : _StageState.pending,
              history: _findHistory(list, stages[index].statuses),
              pendaftar: pendaftar,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Dokumen PPDB / Panitia SMK Nusantara 1',
                    style:
                        TextStyle(fontSize: 10, color: AppColors.textSecondary),
                  ),
                ),
                StatusBadge(label: pendaftar.status.label),
              ],
            ),
          ),
        ],
      ),
    );
  }

  StatusHistory? _findHistory(
      List<StatusHistory> histories, List<StatusPendaftaran> statuses) {
    for (final status in statuses) {
      for (final item in histories.reversed) {
        if (item.status == status) return item;
      }
    }
    return null;
  }

  int _stageIndex(StatusPendaftaran status) {
    return switch (status) {
      StatusPendaftaran.draft || StatusPendaftaran.submitted => 0,
      StatusPendaftaran.verifikasi || StatusPendaftaran.revisi => 1,
      StatusPendaftaran.terverifikasi || StatusPendaftaran.seleksi => 2,
      StatusPendaftaran.diterima ||
      StatusPendaftaran.tidakDiterima ||
      StatusPendaftaran.cadangan =>
        3,
      StatusPendaftaran.daftarUlang => 4,
      StatusPendaftaran.resmiDiterima => 5,
      StatusPendaftaran.gugur => 5,
    };
  }
}

const _headerStyle = TextStyle(
    color: AppColors.onInk, fontSize: 11, fontWeight: FontWeight.w600);

enum _StageState { done, current, pending }

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.number,
    required this.title,
    required this.state,
    required this.history,
    required this.pendaftar,
  });

  final int number;
  final String title;
  final _StageState state;
  final StatusHistory? history;
  final Pendaftar pendaftar;

  @override
  Widget build(BuildContext context) {
    final active = state == _StageState.current;
    final date =
        history?.createdAt ?? (number == 1 ? pendaftar.createdAt : null);
    return Container(
      constraints: const BoxConstraints(minHeight: 78),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      decoration: BoxDecoration(
        color: active ? AppColors.accentLight : AppColors.surface,
        border: const Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$number / $title',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                if (active) ...[
                  const SizedBox(height: 4),
                  Text(
                    state == _StageState.current ? 'Tahap saat ini' : '',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.accentDark),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              date == null
                  ? 'Menunggu'
                  : DateFormat('dd MMM yy\nHH.mm', 'id_ID').format(date),
              style: const TextStyle(
                  fontSize: 10, color: AppColors.textSecondary, height: 1.5),
            ),
          ),
          Expanded(
            child: Icon(
              switch (state) {
                _StageState.done => Icons.draw_outlined,
                _StageState.current => Icons.schedule,
                _StageState.pending => Icons.remove,
              },
              color: switch (state) {
                _StageState.done => AppColors.primary,
                _StageState.current => AppColors.accentDark,
                _StageState.pending => AppColors.textSecondary,
              },
              semanticLabel: switch (state) {
                _StageState.done => 'Selesai',
                _StageState.current => 'Berlangsung',
                _StageState.pending => 'Belum dimulai',
              },
            ),
          ),
        ],
      ),
    );
  }
}
