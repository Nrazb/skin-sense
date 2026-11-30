import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skin_sense/presentation/cubit/auth_cubit.dart';
import 'package:skin_sense/presentation/theme/app_colors.dart';
import 'package:skin_sense/presentation/theme/app_theme.dart';
import 'package:skin_sense/presentation/widgets/circle_icon_button.dart';
import 'package:skin_sense/presentation/widgets/coming_soon.dart';
import 'package:skin_sense/presentation/widgets/info_chip.dart';
import 'package:skin_sense/presentation/widgets/primary_button.dart';
import 'package:skin_sense/presentation/widgets/segmented_tabs.dart';
import 'package:skin_sense/presentation/widgets/sky_background.dart';
import 'package:skin_sense/presentation/widgets/soft_card.dart';

/// Login atau daftar. Selalu opsional: ditutup dengan true bila berhasil, false bila dilewati.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  static Route<bool> route() => MaterialPageRoute(builder: (_) => const AuthPage());

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _hidePassword = true;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _skip() => Navigator.of(context).pop(false);

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    setState(() {
      _emailError = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email) ? null : 'Masukkan alamat email yang valid.';
      _passwordError = password.length >= 8 ? null : 'Kata sandi minimal 8 karakter.';
    });
    if (_emailError != null || _passwordError != null) return;

    final ok = await context.read<AuthCubit>().submit(register: _register, email: email, password: password);
    if (!ok || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_register ? 'Akun berhasil dibuat.' : 'Berhasil masuk.')),
    );
    Navigator.of(context).pop(true);
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required String? error,
    TextInputType? keyboard,
    TextInputAction? action,
    Iterable<String>? autofill,
    bool obscure = false,
    Widget? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: appText(13, weight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboard,
          textInputAction: action,
          autofillHints: autofill,
          obscureText: obscure,
          style: appText(15),
          onChanged: (_) => setState(() {
            _emailError = null;
            _passwordError = null;
          }),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: appText(15, color: AppColors.textMuted),
            errorText: error,
            errorStyle: appText(12, weight: FontWeight.w600),
            prefixIcon: Icon(icon, size: 20, color: AppColors.textMuted),
            suffixIcon: suffix,
            filled: true,
            fillColor: AppColors.tint,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.navy, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SkyBackground(
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                child: Row(
                  children: [
                    CircleIconButton(icon: Icons.chevron_left_rounded, label: 'Kembali', onPressed: _skip),
                    Expanded(
                      child: Text('Akun', textAlign: TextAlign.center, style: appText(17, weight: FontWeight.w800)),
                    ),
                    TextButton(
                      onPressed: _skip,
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48), foregroundColor: AppColors.textMuted),
                      child: const Text('Lewati'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const InfoChip(label: 'AKUN OPSIONAL', icon: Icons.cloud_outlined, size: 11),
                      const SizedBox(height: 12),
                      Text('Simpan hasilmu', style: appText(32, weight: FontWeight.w800, height: 1.1)),
                      const SizedBox(height: 8),
                      Text(
                        'Masuk atau buat akun untuk menyimpan riwayat analisis kulit dan rekomendasi skincare personalmu.',
                        style: appText(15, color: AppColors.textMuted, height: 1.45),
                      ),
                      const SizedBox(height: 20),
                      SoftCard(
                        lifted: true,
                        radius: 28,
                        padding: const EdgeInsets.all(20),
                        child: BlocBuilder<AuthCubit, AuthState>(
                          builder: (context, auth) => Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SegmentedTabs(
                                labels: const ['Masuk', 'Daftar'],
                                index: _register ? 1 : 0,
                                onChanged: (i) => setState(() {
                                  _register = i == 1;
                                  _emailError = null;
                                  _passwordError = null;
                                }),
                              ),
                              const SizedBox(height: 20),
                              _field(
                                label: 'Email',
                                controller: _email,
                                hint: 'contoh@email.com',
                                icon: Icons.mail_outline_rounded,
                                error: _emailError,
                                keyboard: TextInputType.emailAddress,
                                action: TextInputAction.next,
                                autofill: const [AutofillHints.email],
                              ),
                              const SizedBox(height: 16),
                              _field(
                                label: 'Kata Sandi',
                                controller: _password,
                                hint: 'Minimal 8 karakter',
                                icon: Icons.lock_outline_rounded,
                                error: _passwordError,
                                action: TextInputAction.done,
                                autofill: [_register ? AutofillHints.newPassword : AutofillHints.password],
                                obscure: _hidePassword,
                                suffix: IconButton(
                                  tooltip: _hidePassword ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
                                  onPressed: () => setState(() => _hidePassword = !_hidePassword),
                                  icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                ),
                              ),
                              if (!_register)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => showComingSoon(context, 'Pemulihan kata sandi'),
                                    child: const Text('Lupa kata sandi?'),
                                  ),
                                )
                              else
                                const SizedBox(height: 12),
                              if (auth.error != null) ...[
                                Text(auth.error!, style: appText(13, weight: FontWeight.w600, color: AppColors.accentText)),
                                const SizedBox(height: 12),
                              ],
                              PrimaryButton(
                                label: auth.loading ? 'Memproses' : (_register ? 'Daftar' : 'Masuk'),
                                forward: !auth.loading,
                                onPressed: auth.loading ? null : _submit,
                              ),
                              const SizedBox(height: 8),
                              Center(
                                child: TextButton(
                                  onPressed: _skip,
                                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [Text('Lanjut tanpa login'), Icon(Icons.chevron_right_rounded, size: 18)],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: const BoxDecoration(color: AppColors.skyTop, shape: BoxShape.circle),
                                    child: const Icon(Icons.history_rounded, size: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Riwayat Tersimpan', style: appText(14, weight: FontWeight.w800)),
                                        Text(
                                          'Hasil scan dan rutinitasmu bisa dibuka lagi kapan saja.',
                                          style: appText(12, color: AppColors.textMuted, height: 1.4),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.shield_outlined, size: 16, color: AppColors.textMuted),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Riwayat hanya disimpan setelah kamu masuk. Scan tetap bisa dipakai tanpa akun.',
                                      style: appText(12, color: AppColors.textMuted, height: 1.4),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
