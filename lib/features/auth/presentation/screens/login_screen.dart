import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/env.dart';
import '../../../../app/theme.dart';
import '../../../../core/domain/failure.dart';
import '../../../../core/domain/result.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/usecases/login.dart';
import '../auth_providers.dart';

/// Layar login (desain: "Mestakara HR / Login", "Login / Ditolak – Akun
/// Terikat HP Lain", "Login / Sesi Berakhir – Antrean Aman").
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _loginCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  /// Pesan error di atas form (mis. akun terikat HP lain).
  String? _errorTitle;
  String? _errorMessage;

  @override
  void dispose() {
    _loginCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  /// Aturan isian ada di use case Login (domain). Isian kosong ditolak
  /// sebelum tombol masuk ke keadaan memuat.
  Future<void> _submit() async {
    final invalid = validateLoginInput(
      login: _loginCtrl.text,
      password: _passwordCtrl.text,
    );
    if (invalid != null) {
      setState(() {
        _errorTitle = 'Data belum lengkap';
        _errorMessage = invalid;
      });
      return;
    }
    setState(() {
      _loading = true;
      _errorTitle = null;
    });
    final result = await ref
        .read(sessionProvider.notifier)
        .login(_loginCtrl.text, _passwordCtrl.text);
    if (!mounted) return;
    switch (result) {
      case Ok():
        // Router otomatis pindah ke beranda setelah status login berubah.
        setState(() => _loading = false);
      case Err(:final failure):
        setState(() {
          _loading = false;
          _errorTitle = switch (failure) {
            ServerFailure(code: 'device_bound') => 'Akun terikat ke HP lain',
            ValidationFailure() => 'Data belum lengkap',
            _ => 'Gagal masuk',
          };
          _errorMessage = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final expiredNotice = ref.watch(sessionProvider).expiredNotice;

    return Scaffold(
      body: SingleChildScrollView(
        child: Stack(
          children: [
            const GreenHeader(height: 300, child: SizedBox.expand()),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _brand(),
                    const SizedBox(height: 28),
                    _form(expiredNotice),
                    const SizedBox(height: 40),
                    Center(
                      child: Text(
                        'Akun dibuat & kata sandi direset oleh Superadmin. '
                        'Satu akun hanya untuk satu HP.',
                        textAlign: TextAlign.center,
                        style: AppText.caption,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        '© PTPN I (Persero) Regional 2. Hak Cipta Dilindungi.',
                        style: AppText.custom(10, FontWeight.w400, AppColors.textFaint),
                      ),
                    ),
                    if (Env.useMock) _mockHint(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _brand() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Image.asset('assets/images/mestakara_mark.png'),
          ),
          const SizedBox(height: 16),
          Text('Absensi Mestakara', style: AppText.custom(22, FontWeight.w700, Colors.white)),
          const SizedBox(height: 6),
          Text(
            'PTPN I (Persero) Regional 2 · Agrowisata',
            style: AppText.custom(12, FontWeight.w400, const Color(0xFFC8EBD4)),
          ),
        ],
      ),
    );
  }

  Widget _form(String? expiredNotice) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x240F2820), blurRadius: 28, offset: Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Masuk ke Akun Anda', style: AppText.custom(20, FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            'Masuk dengan email, NIK, nomor registrasi, atau username.',
            style: AppText.small,
          ),
          const SizedBox(height: 20),

          // Pesan error (AUTH-07) atau sesi berakhir (AUTH-14).
          if (_errorTitle != null)
            _notice(_errorTitle!, _errorMessage ?? '', Tone.red, Icons.phonelink_lock)
          else if (expiredNotice != null)
            _notice('Sesi berakhir, silakan masuk lagi', expiredNotice, Tone.orange,
                Icons.schedule),

          Text('Email / NIK / No. Registrasi / Username', style: AppText.label),
          const SizedBox(height: 8),
          TextField(
            controller: _loginCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'Masukkan pengenal akun',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: Text('Kata Sandi', style: AppText.label)),
              Text(
                'Lupa? Hubungi Superadmin',
                style: AppText.custom(12, FontWeight.w600, AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _passwordCtrl,
            obscureText: _obscure,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: 'Masukkan kata sandi',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: 20),
          AppButton(
            label: 'Masuk',
            icon: Icons.arrow_forward,
            loading: _loading,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  Widget _notice(String title, String message, Tone tone, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: tone.foreground),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.custom(13, FontWeight.w700, tone.foreground)),
                const SizedBox(height: 2),
                Text(message, style: AppText.custom(12, FontWeight.w400, AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Petunjuk akun contoh — hanya tampil di mode mockup.
  Widget _mockHint() {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: InfoBanner(
        'MODE MOCKUP · kata sandi: 123456\n'
        'siti.rahma (Casual) · dewi.lestari (Casual + atasan)\n'
        'budi.santoso (Tetap + atasan) · rudi.hartono (PKWT, tanpa fitur)\n'
        'hp.lain (contoh akun terikat HP lain)',
        icon: Icons.science_outlined,
      ),
    );
  }
}
