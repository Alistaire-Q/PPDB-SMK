import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ppdb_smk/app/routes.dart';
import 'package:ppdb_smk/core/constants/app_constants.dart';
import 'package:ppdb_smk/core/constants/app_theme.dart';
import 'package:ppdb_smk/core/services/auth_service.dart';
import 'package:ppdb_smk/core/services/demo_session.dart';
import 'package:ppdb_smk/core/services/local_account_service.dart';
import 'package:ppdb_smk/shared/widgets/ink_paper.dart';
import 'package:ppdb_smk/shared/widgets/loading_button.dart';
import 'package:ppdb_smk/features/auth/screens/reset_password_dialog.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    try {
      // Akun yang dibuat lewat "Buat Akun Baru" tersimpan di perangkat.
      final local = await LocalAccountService.authenticate(
        email: email,
        password: password,
      );
      if (local != null) {
        DemoSession.startAsUser(local);
        if (mounted) context.go(AppRoutes.home);
        return;
      }
      if (await LocalAccountService.hasAccount(email)) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Kata sandi tidak cocok dengan akun di perangkat.';
          });
        }
        return;
      }

      await AuthService.login(email: email, password: password);
      final profile = await AuthService.getCurrentProfile();
      final isStaff = profile?.isAdmin == true || profile?.isOperator == true;
      if (mounted) {
        context.go(isStaff ? AppRoutes.adminDashboard : AppRoutes.home);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Email atau kata sandi salah. Periksa kembali akun Anda.';
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showForgotPassword() async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => ResetPasswordDialog(
        initialEmail: _emailController.text.trim(),
      ),
    );
    if (email == null || email.isEmpty) return;
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
      if (mounted) setState(() => _errorMessage = 'Format email tidak valid.');
      return;
    }
    if (await LocalAccountService.hasAccount(email)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Akun ini tersimpan di perangkat. Gunakan kata sandi yang '
              'Anda buat saat mendaftar.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
      return;
    }
    try {
      await AuthService.resetPassword(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Tautan pengaturan kata sandi telah dikirim ke email Anda.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage =
            'Tautan belum dapat dikirim. Coba beberapa saat lagi.');
      }
    }
  }

  Future<void> _previewOperator() async {
    DemoSession.start(operator: true);
    if (!mounted) return;
    context.go(AppRoutes.adminDashboard);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: Stack(
        children: [
          const Positioned.fill(child: MeridianLines()),
          SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                  16, 24, 16, 20 + MediaQuery.viewInsetsOf(context).bottom),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    children: [
                      Container(
                        width: 104,
                        height: 104,
                        padding: const EdgeInsets.all(9),
                        decoration: const BoxDecoration(
                          color: AppColors.paper,
                          shape: BoxShape.circle,
                        ),
                        child: Image.asset(
                          AppConstants.schoolLogo,
                          width: 86,
                          height: 86,
                          fit: BoxFit.contain,
                          semanticLabel: 'Logo SMK Nusantara 1',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        AppConstants.schoolName.toUpperCase(),
                        textAlign: TextAlign.center,
                        style:
                            AppTheme.display(size: 25, color: AppColors.onInk),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'PENERIMAAN PESERTA DIDIK BARU ${AppConstants.defaultTahunAjaran}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.lime,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Maju Bersama, Siap Kerja',
                        style: TextStyle(
                            color: AppColors.onInkMuted, fontSize: 12),
                      ),
                      const SizedBox(height: 28),
                      Container(
                        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                        decoration: BoxDecoration(
                          color: AppColors.paper,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: AppColors.divider),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 18,
                                offset: Offset(0, 8)),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'KARTU AKSES',
                                style: TextStyle(
                                  color: AppColors.accentDark,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text('Masuk Akun',
                                  style: AppTheme.display(size: 26)),
                              const SizedBox(height: 5),
                              const Text(
                                'Gunakan email dan kata sandi PPDB yang sudah terdaftar.',
                                style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12),
                              ),
                              const SizedBox(height: 20),
                              if (_errorMessage != null) ...[
                                Semantics(
                                  liveRegion: true,
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8E9E5),
                                      border:
                                          Border.all(color: AppColors.error),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.error_outline,
                                            color: AppColors.error, size: 20),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _errorMessage!,
                                            style: const TextStyle(
                                                color: AppColors.error,
                                                fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              const _FieldLabel('Email'),
                              const SizedBox(height: 7),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.username],
                                decoration: const InputDecoration(
                                    hintText: 'nama@email.com'),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Email wajib diisi.';
                                  }
                                  if (!RegExp(r'^[^@]+@[^@]+\.[^@]+')
                                      .hasMatch(value)) {
                                    return 'Format email tidak valid.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              const _FieldLabel('Kata Sandi'),
                              const SizedBox(height: 7),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.password],
                                onFieldSubmitted: (_) => _login(),
                                decoration: InputDecoration(
                                  hintText: 'Masukkan kata sandi',
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword
                                        ? 'Tampilkan kata sandi'
                                        : 'Sembunyikan kata sandi',
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                    ),
                                    onPressed: () => setState(() =>
                                        _obscurePassword = !_obscurePassword),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Kata sandi wajib diisi.';
                                  }
                                  if (value.length < 6) {
                                    return 'Kata sandi minimal 6 karakter.';
                                  }
                                  return null;
                                },
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed:
                                      _isLoading ? null : _showForgotPassword,
                                  child: const Text('Lupa kata sandi?'),
                                ),
                              ),
                              LoadingButton(
                                  onPressed: _login,
                                  isLoading: _isLoading,
                                  text: 'MASUK'),
                              const SizedBox(height: 10),
                              OutlinedButton(
                                onPressed: _isLoading
                                    ? null
                                    : () => context.go(AppRoutes.register),
                                child: const Text('BUAT AKUN BARU'),
                              ),
                              const SizedBox(height: 16),
                              const Divider(),
                              const Text(
                                'Pratinjau area operator dengan data contoh.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11),
                              ),
                              TextButton(
                                key: const Key('preview-operator-button'),
                                onPressed:
                                    _isLoading ? null : _previewOperator,
                                child: const Text('Pratinjau Meja Operator'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Belum punya kartu peserta? Buat akun terlebih dahulu. Pendaftaran tidak dipungut biaya.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.onInkMuted,
                            fontSize: 12,
                            height: 1.5),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Panitia PPDB · Gedung A Lt. 1 · Senin–Jumat 07.00–14.00',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.onInkMuted,
                            fontSize: 10,
                            height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600));
  }
}
