import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/models/dokumen.dart';
import 'package:ppdb_smk/core/models/jurusan.dart';
import 'package:ppdb_smk/core/models/pendaftar.dart';
import 'package:ppdb_smk/core/providers/app_providers.dart';
import 'package:ppdb_smk/core/services/demo_data.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/dokumen_service.dart';
import 'package:ppdb_smk/core/services/pendaftaran_service.dart';
import 'package:ppdb_smk/core/services/supabase_service.dart';
import 'package:ppdb_smk/shared/widgets/custom_text_field.dart';
import 'package:ppdb_smk/shared/widgets/status_badge.dart';
import 'package:ppdb_smk/shared/widgets/ink_paper.dart';
import 'package:url_launcher/url_launcher.dart';

/// Formulir pendaftaran multi-step yang terhubung ke Supabase.
class PendaftaranScreen extends ConsumerStatefulWidget {
  const PendaftaranScreen({super.key});

  @override
  ConsumerState<PendaftaranScreen> createState() => _PendaftaranScreenState();
}

class _PendaftaranScreenState extends ConsumerState<PendaftaranScreen> {
  final _pageController = PageController();
  final _formKeys = List.generate(5, (_) => GlobalKey<FormState>());

  int _currentStep = 0;
  static const int _totalSteps = 5;

  bool _isLoading = true;
  String? _loadError;
  bool _isSaving = false;
  bool _isSubmitting = false;

  // Data tersimpan
  String? _pendaftarId;
  String? _noPendaftaran;
  String? _periodeId;
  String? _fotoUrl;
  String? _catatan;
  int _gelombang = 1;
  StatusPendaftaran _status = StatusPendaftaran.draft;
  bool _isLocked = false;

  List<Jurusan> _jurusanList = const [];
  Map<JenisDokumen, Dokumen> _docs = {};
  final Set<JenisDokumen> _uploading = {};

  // Step 1
  final _namaController = TextEditingController();
  final _nisnController = TextEditingController();
  final _nikController = TextEditingController();
  final _tempatLahirController = TextEditingController();
  final _alamatController = TextEditingController();
  final _rtController = TextEditingController();
  final _rwController = TextEditingController();
  final _kelurahanController = TextEditingController();
  final _kecamatanController = TextEditingController();
  final _kabupatenController = TextEditingController();
  final _provinsiController = TextEditingController();
  final _kodePosController = TextEditingController();
  final _noHpController = TextEditingController();
  final _emailController = TextEditingController();
  String _jenisKelamin = 'Laki-laki';
  String _agama = 'Islam';
  DateTime? _tanggalLahir;

  // Step 2
  final _namaAyahController = TextEditingController();
  final _pekerjaanAyahController = TextEditingController();
  final _noHpAyahController = TextEditingController();
  final _namaIbuController = TextEditingController();
  final _pekerjaanIbuController = TextEditingController();
  final _noHpIbuController = TextEditingController();
  final _namaWaliController = TextEditingController();
  final _pekerjaanWaliController = TextEditingController();
  String _penghasilanOrtu = 'Rp 1.000.000 - Rp 3.000.000';
  String _statusTempatTinggal = 'Bersama orang tua';
  final _noHpOrangTuaController = TextEditingController();

  // Step 3
  final _asalSekolahController = TextEditingController();
  final _npsnController = TextEditingController();
  final _alamatSekolahController = TextEditingController();
  final _nilaiRataRataController = TextEditingController();

  // Step 4
  String? _jurusan1Id;
  JalurSeleksi _jalurSeleksi = JalurSeleksi.prestasiAkademik;
  TingkatPrestasi? _prestasiLevel;

  /// Jalur yang masih ditampilkan pada formulir.
  static const _jalurTersedia = [
    JalurSeleksi.prestasiAkademik,
    JalurSeleksi.prestasiNonAkademik,
  ];

  String get _email => DemoSession.isActive
      ? DemoData.currentUser.email
      : SupabaseService.currentUser?.email ?? '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final existing = await ref.read(currentPendaftarProvider.future);
      final jurusan = await ref.read(jurusanListProvider.future);
      final periode = await ref.read(periodeAktifProvider.future);

      if (!mounted) return;
      setState(() {
        _jurusanList = jurusan;
        _periodeId = periode?.id;
        _gelombang = periode?.gelombang ?? 1;
        _emailController.text = _email;
        if (existing != null) {
          _applyExisting(existing);
        }
        _isLoading = false;
      });

      if (existing?.id != null) {
        await _loadDokumen();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString();
        _isLoading = false;
      });
    }
  }

  void _applyExisting(Pendaftar p) {
    _pendaftarId = p.id;
    _noPendaftaran = p.noPendaftaran;
    _periodeId = p.periodeId ?? _periodeId;
    _fotoUrl = p.fotoUrl;
    _catatan = p.catatan;
    _gelombang = p.gelombang ?? _gelombang;
    _status = p.status;
    // Mode demo membuka formulir agar alur A.1-A.5 dapat dicoba; data tetap
    // hanya tersimpan di memori. Pendaftar sungguhan tetap terkunci.
    _isLocked = !DemoSession.isActive &&
        p.status != StatusPendaftaran.draft &&
        p.status != StatusPendaftaran.revisi;

    _namaController.text = p.namaLengkap;
    _nisnController.text = p.nisn;
    _nikController.text = p.nik;
    _tempatLahirController.text = p.tempatLahir;
    _tanggalLahir = p.tanggalLahir;
    _jenisKelamin = p.jenisKelamin;
    _agama = p.agama;
    _alamatController.text = p.alamat;
    _rtController.text = p.rt;
    _rwController.text = p.rw;
    _kelurahanController.text = p.kelurahan;
    _kecamatanController.text = p.kecamatan;
    _kabupatenController.text = p.kabupaten;
    _provinsiController.text = p.provinsi;
    _kodePosController.text = p.kodePos;
    _noHpController.text = p.noHp;

    _namaAyahController.text = p.namaAyah;
    _pekerjaanAyahController.text = p.pekerjaanAyah;
    _noHpAyahController.text = p.noHpAyah;
    _namaIbuController.text = p.namaIbu;
    _pekerjaanIbuController.text = p.pekerjaanIbu;
    _noHpIbuController.text = p.noHpIbu;
    _namaWaliController.text = p.namaWali ?? '';
    _pekerjaanWaliController.text = p.pekerjaanWali ?? '';
    _penghasilanOrtu = p.penghasilanOrtu;
    _statusTempatTinggal = p.statusTempatTinggal;
    _noHpOrangTuaController.text =
        p.statusTempatTinggal == 'Bersama wali' ? p.noHpWali ?? '' : p.noHpAyah;

    _asalSekolahController.text = p.asalSekolah;
    _npsnController.text = p.npsn;
    _alamatSekolahController.text = p.alamatSekolah;
    _nilaiRataRataController.text = p.nilaiRataRata.toString();

    _jurusan1Id =
        _jurusanList.any((j) => j.id == p.jurusan1Id) ? p.jurusan1Id : null;
    _jalurSeleksi = _jalurTersedia.contains(p.jalurSeleksi)
        ? p.jalurSeleksi
        : JalurSeleksi.prestasiAkademik;
    final matchPrestasi =
        TingkatPrestasi.values.where((e) => e.name == p.prestasiLevel).toList();
    _prestasiLevel = matchPrestasi.isEmpty ? null : matchPrestasi.first;
  }

  Future<void> _loadDokumen() async {
    if (_pendaftarId == null) return;
    try {
      final docs = await DokumenService.getByPendaftar(_pendaftarId!);
      if (!mounted) return;
      setState(() {
        _docs = {for (final doc in docs) doc.jenisDokumen: doc};
      });
    } catch (_) {
      // Dokumen bisa dimuat ulang saat upload berikutnya.
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _namaController.dispose();
    _nisnController.dispose();
    _nikController.dispose();
    _tempatLahirController.dispose();
    _alamatController.dispose();
    _rtController.dispose();
    _rwController.dispose();
    _kelurahanController.dispose();
    _kecamatanController.dispose();
    _kabupatenController.dispose();
    _provinsiController.dispose();
    _kodePosController.dispose();
    _noHpController.dispose();
    _emailController.dispose();
    _namaAyahController.dispose();
    _pekerjaanAyahController.dispose();
    _noHpAyahController.dispose();
    _namaIbuController.dispose();
    _pekerjaanIbuController.dispose();
    _noHpIbuController.dispose();
    _namaWaliController.dispose();
    _pekerjaanWaliController.dispose();
    _noHpOrangTuaController.dispose();
    _asalSekolahController.dispose();
    _npsnController.dispose();
    _alamatSekolahController.dispose();
    _nilaiRataRataController.dispose();
    super.dispose();
  }

  Pendaftar _buildPendaftar({StatusPendaftaran? status}) {
    return Pendaftar(
      id: _pendaftarId,
      userId: SupabaseService.currentUser?.id,
      noPendaftaran: _noPendaftaran,
      periodeId: _periodeId,
      namaLengkap: _namaController.text.trim(),
      nisn: _nisnController.text.trim(),
      nik: _nikController.text.trim(),
      tempatLahir: _tempatLahirController.text.trim(),
      tanggalLahir: _tanggalLahir ?? DateTime(2010),
      jenisKelamin: _jenisKelamin,
      agama: _agama,
      alamat: _alamatController.text.trim(),
      rt: _valueOrDash(_rtController.text),
      rw: _valueOrDash(_rwController.text),
      kelurahan: _valueOrDash(_kelurahanController.text),
      kecamatan: _valueOrDash(_kecamatanController.text),
      kabupaten: _valueOrDash(_kabupatenController.text),
      provinsi: _valueOrDash(_provinsiController.text),
      kodePos: _valueOrDash(_kodePosController.text),
      noHp: _noHpController.text.trim(),
      email: _email,
      namaAyah: _namaAyahController.text.trim(),
      pekerjaanAyah: _pekerjaanAyahController.text.trim(),
      namaIbu: _namaIbuController.text.trim(),
      pekerjaanIbu: _pekerjaanIbuController.text.trim(),
      noHpIbu: _noHpIbuController.text.trim(),
      namaWali: _nullable(_namaWaliController.text),
      pekerjaanWali: _nullable(_pekerjaanWaliController.text),
      asalSekolah: _asalSekolahController.text.trim(),
      npsn: _npsnController.text.trim(),
      alamatSekolah: _alamatSekolahController.text.trim(),
      nilaiRataRata: double.tryParse(_nilaiRataRataController.text.trim()) ?? 0,
      jurusan1Id: _jurusan1Id ?? '',
      noHpAyah: _statusTempatTinggal == 'Bersama orang tua'
          ? _noHpOrangTuaController.text.trim()
          : _noHpAyahController.text.trim(),
      noHpWali: _statusTempatTinggal == 'Bersama wali'
          ? _noHpOrangTuaController.text.trim()
          : null,
      penghasilanOrtu: _penghasilanOrtu,
      statusTempatTinggal: _statusTempatTinggal,
      jalurSeleksi: _jalurSeleksi,
      prestasiLevel: _prestasiLevel?.name,
      prestasiPoin: _prestasiLevel?.poin ?? 0,
      status: status ?? _status,
      gelombang: _gelombang,
      fotoUrl: _fotoUrl,
      catatan: _catatan,
    );
  }

  String _valueOrDash(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? '-' : trimmed;
  }

  String? _nullable(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _saveDraftFromForm() async {
    if (!(_formKeys[_currentStep].currentState?.validate() ?? false)) return;
    if (_jurusan1Id == null) {
      _snack(
        'Pilih jurusan pada langkah 4 agar draf dapat disimpan.',
        isError: true,
      );
      return;
    }
    if (await _saveDraft()) {
      _snack('Draf pendaftaran berhasil disimpan.');
    }
  }

  Future<bool> _saveDraft() async {
    if (_jurusan1Id == null) return false;

    setState(() => _isSaving = true);
    try {
      final status = _status == StatusPendaftaran.revisi
          ? StatusPendaftaran.revisi
          : StatusPendaftaran.draft;
      final draft = _buildPendaftar(status: status);
      final saved = await PendaftaranService.saveDraft(draft);
      if (!mounted) return false;
      setState(() {
        _pendaftarId = saved.id;
        _noPendaftaran = saved.noPendaftaran;
        _status = saved.status;
      });
      ref.invalidate(currentPendaftarProvider);
      return true;
    } catch (error) {
      if (mounted) {
        _snack('Gagal menyimpan draft: $error', isError: true);
      }
      return false;
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _nextStep() async {
    final form = _formKeys[_currentStep].currentState;
    if (form != null && !form.validate()) return;

    if (_currentStep == 0 && _tanggalLahir == null) {
      _snack('Tanggal lahir wajib diisi.', isError: true);
      return;
    }

    if (_currentStep == 3) {
      if (_jurusan1Id == null) {
        _snack('Pilih jurusan pilihan 1 terlebih dahulu.', isError: true);
        return;
      }
      final saved = await _saveDraft();
      if (!saved) return;
      await _loadDokumen();
    }

    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalLahir ?? DateTime(2010, 1, 1),
      firstDate: DateTime(2004),
      lastDate: DateTime(2013, 12, 31),
      helpText: 'Pilih Tanggal Lahir',
    );
    if (picked != null) setState(() => _tanggalLahir = picked);
  }

  Future<void> _upload(JenisDokumen jenis) async {
    if (_pendaftarId == null) {
      final saved = await _saveDraft();
      if (!saved || _pendaftarId == null) return;
    }

    setState(() => _uploading.add(jenis));
    try {
      final doc = await DokumenService.pickAndUpload(
        pendaftarId: _pendaftarId!,
        jenis: jenis,
      );
      if (doc != null && mounted) {
        setState(() => _docs[jenis] = doc);
        _snack('${jenis.label} berhasil diunggah.');
      }
    } catch (error) {
      if (mounted) _snack('Gagal upload: $error', isError: true);
    } finally {
      if (mounted) setState(() => _uploading.remove(jenis));
    }
  }

  Future<void> _openDokumen(Dokumen doc) async {
    try {
      final url = await DokumenService.signedUrl(doc);
      final uri = Uri.parse(url);
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw Exception('Tidak dapat membuka file');
      }
    } catch (error) {
      if (mounted) _snack('Gagal membuka file: $error', isError: true);
    }
  }

  Future<void> _submit() async {
    if (_jurusan1Id == null) {
      _snack('Jurusan belum dipilih.', isError: true);
      return;
    }

    final missing = JenisDokumen.values
        .where((d) => d.tampil && d.wajib)
        .where((d) => !_docs.containsKey(d))
        .map((d) => d.label)
        .toList();

    if (missing.isNotEmpty) {
      _snack(
        'Berkas wajib belum lengkap: ${missing.join(', ')}',
        isError: true,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final saved = await PendaftaranService.submit(
        _buildPendaftar(status: StatusPendaftaran.submitted),
      );

      ref.invalidate(currentPendaftarProvider);
      ref.invalidate(pendaftarRealtimeProvider);
      ref.invalidate(daftarUlangSayaProvider);

      if (!mounted) return;
      setState(() {
        _pendaftarId = saved.id;
        _noPendaftaran = saved.noPendaftaran;
        _status = saved.status;
        _isLocked = true;
      });

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          icon: const Icon(
            Icons.check_circle,
            color: AppColors.success,
            size: 48,
          ),
          title: const Text('Pendaftaran Berhasil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pendaftaran Anda telah dikirim dan akan diverifikasi oleh panitia.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Nomor Pendaftaran',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      saved.noPendaftaran ?? '-',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.go(AppRoutes.status);
              },
              child: const Text('Lihat Status'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.push(AppRoutes.kartuPendaftaran);
              },
              child: const Text('Kartu Pendaftaran'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) _snack('Gagal submit: $error', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _snack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Formulir Pendaftaran')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 56, color: AppColors.error),
                const SizedBox(height: 12),
                const Text(
                  'Gagal memuat data pendaftaran',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  _loadError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _isLoading = true;
                      _loadError = null;
                    });
                    _loadData();
                  },
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_isLocked) return _buildLockedView();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 82,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Formulir Pendaftaran'),
            const SizedBox(height: 5),
            Text(
              'LAMPIRAN A.${_currentStep + 1} / ${_stepTitle(_currentStep).toUpperCase()}',
              style: const TextStyle(
                color: AppColors.lime,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildStepIndicator(),
          if (_status == StatusPendaftaran.revisi)
            Container(
              width: double.infinity,
              color: AppColors.warning.withOpacity(0.12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.warning, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Berkas perlu diperbaiki. Periksa catatan dari panitia, '
                      'lengkapi berkas, lalu submit ulang.',
                      style:
                          TextStyle(fontSize: 12, color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          if (DemoSession.isPreview)
            Container(
              width: double.infinity,
              color: AppColors.accentLight,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: const Row(
                children: [
                  Icon(Icons.science_outlined,
                      color: AppColors.accentDark, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mode demo: formulir dapat dicoba. Data tidak dikirim ke server.',
                      style:
                          TextStyle(fontSize: 12, color: AppColors.accentDark),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStep1(),
                _buildStep2(),
                _buildStep3(),
                _buildStep4(),
                _buildStep5(),
              ],
            ),
          ),
          _buildBottomButtons(),
        ],
      ),
    );
  }

  Widget _buildLockedView() {
    return Scaffold(
      appBar: AppBar(title: const Text('Formulir Pendaftaran')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.assignment_turned_in,
                  size: 48,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _status == StatusPendaftaran.diterima ||
                        _status == StatusPendaftaran.resmiDiterima
                    ? 'Pendaftaran Telah Selesai'
                    : 'Pendaftaran Sudah Dikirim',
                textAlign: TextAlign.center,
                style: AppTheme.display(size: 20),
              ),
              const SizedBox(height: 6),
              Text(
                _status.lockLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              if (_noPendaftaran != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Nomor Pendaftaran',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        _noPendaftaran!,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      StatusBadge(label: _status.label),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => context.go(AppRoutes.status),
                  icon: const Icon(Icons.track_changes),
                  label: const Text('Lihat Status Pendaftaran'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.push(AppRoutes.kartuPendaftaran),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('Unduh Kartu Pendaftaran'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _stepTitle(int step) {
    return const [
      'Data Pribadi',
      'Data Orang Tua / Wali',
      'Asal Sekolah',
      'Pilihan Jurusan',
      'Unggah Berkas',
    ][step];
  }

  Widget _buildStepIndicator() {
    const labels = ['Pribadi', 'Orang Tua', 'Sekolah', 'Jurusan', 'Berkas'];

    return Container(
      color: AppColors.paper,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      child: Row(
        children: [
          for (var index = 0; index < _totalSteps; index++) ...[
            Expanded(
              child: _buildStepLabel(
                index: index,
                label: labels[index],
              ),
            ),
            if (index < _totalSteps - 1)
              Expanded(
                child: Align(
                  alignment: const Alignment(0, -0.5),
                  child: Container(
                    height: 2,
                    color: index < _currentStep
                        ? AppColors.primary
                        : AppColors.divider,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildStepLabel({required int index, required String label}) {
    final isActive = index == _currentStep;
    final isCompleted = index < _currentStep;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppColors.primary),
            color: isCompleted
                ? AppColors.primary
                : isActive
                    ? AppColors.accent
                    : AppColors.surface,
          ),
          child: Center(
            child: isCompleted
                ? const Icon(
                    Icons.check,
                    size: 15,
                    color: AppColors.onInk,
                  )
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isActive ? AppColors.ink : AppColors.primary,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 8,
            color: isActive || isCompleted
                ? AppColors.primary
                : AppColors.textSecondary,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildStep1() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKeys[0],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Data Pribadi'),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _namaController,
              label: 'Nama Lengkap *',
              hint: 'Sesuai ijazah/akta kelahiran',
              prefixIcon: Icons.person_outline,
              textCapitalization: TextCapitalization.words,
              validator: _required,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _nisnController,
              label: 'NISN *',
              hint: '10 digit NISN',
              prefixIcon: Icons.badge_outlined,
              keyboardType: TextInputType.number,
              maxLength: 10,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Wajib diisi';
                if (v.length != 10) return 'NISN harus 10 digit';
                return null;
              },
            ),
            const SizedBox(height: 6),
            CustomTextField(
              controller: _nikController,
              label: 'NIK *',
              hint: '16 digit NIK',
              prefixIcon: Icons.credit_card,
              keyboardType: TextInputType.number,
              maxLength: 16,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Wajib diisi';
                if (v.length != 16) return 'NIK harus 16 digit';
                return null;
              },
            ),
            const SizedBox(height: 6),
            CustomTextField(
              controller: _tempatLahirController,
              label: 'Tempat Lahir *',
              hint: 'Contoh: Jakarta',
              prefixIcon: Icons.location_city,
              textCapitalization: TextCapitalization.words,
              validator: _required,
            ),
            const SizedBox(height: 16),
            const Text(
              'Tanggal Lahir *',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _selectDate,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today,
                        size: 20, color: AppColors.textHint),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _tanggalLahir == null
                            ? 'Pilih tanggal lahir'
                            : DateFormat('dd MMMM yyyy', 'id_ID')
                                .format(_tanggalLahir!),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _tanggalLahir == null
                              ? AppColors.textHint
                              : AppColors.textPrimary,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Jenis Kelamin *',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: ['Laki-laki', 'Perempuan'].map((jk) {
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: jk == 'Laki-laki' ? 8 : 0,
                      left: jk == 'Perempuan' ? 8 : 0,
                    ),
                    child: ChoiceChip(
                      label: SizedBox(
                        width: double.infinity,
                        child: Text(jk, textAlign: TextAlign.center),
                      ),
                      selected: _jenisKelamin == jk,
                      onSelected: (selected) {
                        if (selected) setState(() => _jenisKelamin = jk);
                      },
                      selectedColor: AppColors.primary.withOpacity(0.2),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              'Agama *',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _agama,
              items: const [
                'Islam',
                'Kristen',
                'Katolik',
                'Hindu',
                'Buddha',
                'Konghucu',
              ].map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
              onChanged: (v) => setState(() => _agama = v!),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.people_outline,
                    size: 20, color: AppColors.textHint),
              ),
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _alamatController,
              label: 'Alamat Lengkap *',
              hint: 'Jalan, RT/RW, Kelurahan, Kecamatan',
              prefixIcon: Icons.home_outlined,
              maxLines: 2,
              validator: _required,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: _rtController,
                    label: 'RT',
                    hint: '001',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CustomTextField(
                    controller: _rwController,
                    label: 'RW',
                    hint: '002',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _kelurahanController,
              label: 'Kelurahan / Desa',
              hint: 'Nama kelurahan',
              prefixIcon: Icons.location_on_outlined,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _kecamatanController,
              label: 'Kecamatan',
              hint: 'Nama kecamatan',
              prefixIcon: Icons.map_outlined,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _kabupatenController,
              label: 'Kabupaten / Kota',
              hint: 'Nama kabupaten/kota',
              prefixIcon: Icons.location_city_outlined,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _provinsiController,
              label: 'Provinsi',
              hint: 'Nama provinsi',
              prefixIcon: Icons.public,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _kodePosController,
              label: 'Kode Pos',
              hint: '12345',
              keyboardType: TextInputType.number,
              maxLength: 5,
            ),
            const SizedBox(height: 6),
            CustomTextField(
              controller: _noHpController,
              label: 'No. HP / WhatsApp *',
              hint: '08xxxxxxxxxx',
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Wajib diisi';
                if (v.length < 10) return 'Minimal 10 digit';
                return null;
              },
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _emailController,
              label: 'Email',
              hint: 'Email akun',
              prefixIcon: Icons.email_outlined,
              readOnly: true,
              enabled: false,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: PaperCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKeys[1],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('Data Ayah'),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _namaAyahController,
                label: 'Nama Ayah *',
                hint: 'Nama lengkap ayah',
                prefixIcon: Icons.person_outline,
                textCapitalization: TextCapitalization.words,
                validator: _required,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                controller: _pekerjaanAyahController,
                label: 'Pekerjaan Ayah *',
                hint: 'Contoh: PNS, Wiraswasta',
                prefixIcon: Icons.work_outline,
                validator: _required,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                key: const Key('parent-phone-field'),
                controller: _noHpOrangTuaController,
                label: 'No. HP Orang Tua / Wali *',
                hint: '08xxxxxxxxxx',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'No. HP orang tua atau wali wajib diisi';
                  }
                  if (value.trim().length < 10) return 'Minimal 10 digit';
                  return null;
                },
              ),
              const SizedBox(height: 24),
              _sectionTitle('Data Ibu'),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _namaIbuController,
                label: 'Nama Ibu *',
                hint: 'Nama lengkap ibu',
                prefixIcon: Icons.person_outline,
                textCapitalization: TextCapitalization.words,
                validator: _required,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                controller: _pekerjaanIbuController,
                label: 'Pekerjaan Ibu *',
                hint: 'Contoh: Ibu Rumah Tangga, PNS',
                prefixIcon: Icons.work_outline,
                validator: _required,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                key: const Key('income-field'),
                initialValue: _penghasilanOrtu,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Penghasilan Orang Tua per Bulan *',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                items: const [
                  'Kurang dari Rp 1.000.000',
                  'Rp 1.000.000 - Rp 3.000.000',
                  'Rp 3.000.000 - Rp 5.000.000',
                  'Rp 5.000.000 - Rp 10.000.000',
                  'Lebih dari Rp 10.000.000',
                ]
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (v) => setState(() => _penghasilanOrtu = v!),
              ),
              const SizedBox(height: 24),
              const Text(
                'Status Tempat Tinggal *',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in const [
                    'Bersama orang tua',
                    'Bersama wali',
                    'Kost',
                    'Asrama',
                    'Lainnya',
                  ])
                    ChoiceChip(
                      label: Text(status),
                      selected: _statusTempatTinggal == status,
                      onSelected: (_) =>
                          setState(() => _statusTempatTinggal = status),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Mohon isi sesuai dokumen resmi (KK / akta).',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const Key('save-draft-button'),
                  onPressed: _isSaving ? null : _saveDraftFromForm,
                  child: Text(_isSaving ? 'Menyimpan draf...' : 'SIMPAN DRAF'),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep3() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKeys[2],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Data Asal Sekolah'),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _asalSekolahController,
              label: 'Nama Sekolah Asal (SMP/MTs) *',
              hint: 'Contoh: SMPN 1 Jakarta',
              prefixIcon: Icons.school_outlined,
              textCapitalization: TextCapitalization.words,
              validator: _required,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              controller: _npsnController,
              label: 'NPSN Sekolah',
              hint: '8 digit NPSN',
              prefixIcon: Icons.numbers,
              keyboardType: TextInputType.number,
              maxLength: 8,
            ),
            const SizedBox(height: 6),
            CustomTextField(
              controller: _alamatSekolahController,
              label: 'Alamat Sekolah',
              hint: 'Alamat lengkap sekolah asal',
              prefixIcon: Icons.location_on_outlined,
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              controller: _nilaiRataRataController,
              label: 'Nilai Rata-rata Rapor *',
              hint: 'Contoh: 85.5',
              prefixIcon: Icons.grade_outlined,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Wajib diisi';
                final nilai = double.tryParse(v);
                if (nilai == null) return 'Format tidak valid';
                if (nilai < 0 || nilai > 100) return 'Nilai 0-100';
                return null;
              },
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.info.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.info.withOpacity(0.2)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: AppColors.info, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Nilai rata-rata rapor semester 1-5 digunakan sebagai '
                      'komponen penilaian akademik. Pastikan sesuai dokumen rapor.',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStep4() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKeys[3],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Pilihan Jurusan'),
            const SizedBox(height: 8),
            const Text(
              'Pilih satu jurusan yang paling diminati.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            const Text(
              'Jurusan Pilihan *',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _jurusan1Id,
              isExpanded: true,
              hint: const Text('Pilih jurusan', style: TextStyle(fontSize: 13)),
              items: _jurusanList
                  .map((j) => DropdownMenuItem(
                        value: j.id,
                        child: Text(
                          '${j.kode} / ${j.nama}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _jurusan1Id = v),
              validator: (v) => v == null ? 'Pilih jurusan' : null,
            ),
            const SizedBox(height: 24),
            const Text(
              'Jalur Seleksi',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            ..._jalurTersedia.map((jalur) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: RadioListTile<JalurSeleksi>(
                  value: jalur,
                  groupValue: _jalurSeleksi,
                  onChanged: (v) => setState(() => _jalurSeleksi = v!),
                  title: Text(
                    jalur.label,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(jalur.deskripsi,
                      style: const TextStyle(fontSize: 12)),
                  activeColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: _jalurSeleksi == jalur
                          ? AppColors.primary
                          : AppColors.divider,
                    ),
                  ),
                  tileColor: _jalurSeleksi == jalur
                      ? AppColors.primary.withOpacity(0.05)
                      : null,
                ),
              );
            }),
            if (_jalurSeleksi == JalurSeleksi.prestasiNonAkademik) ...[
              const SizedBox(height: 8),
              const Text(
                'Tingkat Prestasi *',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<TingkatPrestasi>(
                value: _prestasiLevel,
                isExpanded: true,
                hint: const Text('Pilih tingkat prestasi',
                    style: TextStyle(fontSize: 13)),
                items: TingkatPrestasi.values
                    .map((t) => DropdownMenuItem(
                          value: t,
                          child: Text(t.label,
                              style: const TextStyle(fontSize: 13)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _prestasiLevel = v),
                validator: (v) {
                  if (_jalurSeleksi == JalurSeleksi.prestasiNonAkademik &&
                      v == null) {
                    return 'Pilih tingkat prestasi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              const Text(
                'Unggah piagam/sertifikat pada langkah Berkas.',
                style: TextStyle(fontSize: 12, color: AppColors.textHint),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStep5() {
    final wajib =
        JenisDokumen.values.where((d) => d.tampil && d.wajib).toList();
    final uploadedWajib = wajib.where((d) => _docs.containsKey(d)).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKeys[4],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Upload Berkas'),
            const SizedBox(height: 8),
            const Text(
              'Format JPG, PNG, atau PDF. Maksimal 5 MB per file. '
              'Berkas wajib ditandai dengan tanda *.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: uploadedWajib == wajib.length
                    ? AppColors.success.withOpacity(0.08)
                    : AppColors.warning.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    uploadedWajib == wajib.length
                        ? Icons.check_circle
                        : Icons.pending_actions,
                    color: uploadedWajib == wajib.length
                        ? AppColors.success
                        : AppColors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Berkas wajib: $uploadedWajib dari ${wajib.length} terunggah',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...JenisDokumen.values.where((d) => d.tampil).map(_buildUploadItem),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.info.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.info.withOpacity(0.2)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: AppColors.info, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pastikan semua berkas jelas dan mudah dibaca. Berkas buram '
                      'atau tidak lengkap dapat menyebabkan penundaan verifikasi.',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadItem(JenisDokumen jenis) {
    final doc = _docs[jenis];
    final isUploading = _uploading.contains(jenis);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: doc?.statusVerifikasi == StatusVerifikasi.valid
              ? AppColors.success.withOpacity(0.4)
              : AppColors.divider,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (jenis.wajib ? AppColors.primary : AppColors.textHint)
                  .withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              doc != null ? Icons.description : Icons.upload_file_outlined,
              color: jenis.wajib ? AppColors.primary : AppColors.textHint,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        jenis.label,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (jenis.wajib)
                      const Text(
                        ' *',
                        style: TextStyle(
                          color: AppColors.error,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    const Spacer(),
                    if (doc != null) _statusBadgeFor(doc.statusVerifikasi),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  doc?.fileName ?? jenis.deskripsi,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.textHint),
                ),
                if (doc?.catatan != null && doc!.catatan!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Catatan: ${doc.catatan}',
                    style:
                        const TextStyle(fontSize: 10, color: AppColors.error),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: isUploading ? null : () => _upload(jenis),
                      icon: isUploading
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.upload_file, size: 15),
                      label: Text(
                        doc == null ? 'Upload' : 'Ganti',
                        style: const TextStyle(fontSize: 11),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        minimumSize: const Size(48, 44),
                      ),
                    ),
                    if (doc != null) ...[
                      const SizedBox(width: 6),
                      TextButton.icon(
                        onPressed: () => _openDokumen(doc),
                        icon: const Icon(Icons.visibility_outlined, size: 15),
                        label:
                            const Text('Lihat', style: TextStyle(fontSize: 11)),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          minimumSize: const Size(48, 44),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadgeFor(StatusVerifikasi status) {
    switch (status) {
      case StatusVerifikasi.valid:
        return StatusBadge.success(status.label);
      case StatusVerifikasi.tidakValid:
        return StatusBadge.error(status.label);
      case StatusVerifikasi.menunggu:
        return StatusBadge.warning(status.label);
    }
  }

  Widget _sectionTitle(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'A.${_currentStep + 1} / ${_stepTitle(_currentStep)}',
          style: AppTheme.display(size: 23),
        ),
        const SizedBox(height: 7),
        const SizedBox(
          width: 110,
          child: Divider(color: AppColors.accent, thickness: 3),
        ),
      ],
    );
  }

  String? _required(String? value) {
    return value == null || value.trim().isEmpty ? 'Wajib diisi' : null;
  }

  Widget _buildBottomButtons() {
    final isLast = _currentStep == _totalSteps - 1;
    final isFirst = _currentStep == 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (!isFirst) ...[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSaving || _isSubmitting ? null : _previousStep,
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Kembali'),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 2,
              child: isLast
                  ? SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(Icons.send, size: 18),
                        label: Text(
                          _isSubmitting ? 'Mengirim...' : 'Submit Pendaftaran',
                        ),
                      ),
                    )
                  : SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _nextStep,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(Icons.arrow_forward, size: 18),
                        label: Text(_isSaving ? 'Menyimpan...' : 'Lanjut'),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

extension on StatusPendaftaran {
  String get lockLabel {
    switch (this) {
      case StatusPendaftaran.submitted:
        return 'Berkas Anda sedang menunggu verifikasi panitia.';
      case StatusPendaftaran.revisi:
        return 'Berkas perlu diperbaiki.';
      case StatusPendaftaran.verifikasi:
        return 'Berkas Anda sedang diverifikasi panitia.';
      case StatusPendaftaran.terverifikasi:
        return 'Berkas Anda sudah terverifikasi dan menunggu proses seleksi.';
      case StatusPendaftaran.seleksi:
        return 'Anda sedang berada dalam proses seleksi.';
      case StatusPendaftaran.diterima:
        return 'Selamat! Anda diterima. Silakan lakukan daftar ulang.';
      case StatusPendaftaran.tidakDiterima:
        return 'Anda belum diterima pada seleksi ini.';
      case StatusPendaftaran.cadangan:
        return 'Anda berada di daftar cadangan. Pantau informasi berikutnya.';
      case StatusPendaftaran.daftarUlang:
        return 'Anda sedang dalam proses daftar ulang.';
      case StatusPendaftaran.resmiDiterima:
        return 'Anda resmi menjadi siswa baru. Selamat bergabung!';
      case StatusPendaftaran.gugur:
        return 'Pendaftaran Anda dinyatakan gugur karena tidak daftar ulang.';
      case StatusPendaftaran.draft:
        return 'Draft pendaftaran.';
    }
  }
}
