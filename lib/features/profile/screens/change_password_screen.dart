import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/api_client.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/auth_api.dart';

/// Layar "Ganti Kata Sandi" (AUTH-12).
///
/// Alur: isi 3 kolom → cek di HP (minimal 8 karakter & sama) →
/// kirim ke server → kembali ke Profil.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    String? error;
    if (_current.text.isEmpty) {
      error = 'Isi kata sandi saat ini.';
    } else if (_new.text.length < 8) {
      error = 'Kata sandi baru minimal 8 karakter.';
    } else if (_new.text != _confirm.text) {
      error = 'Ulangi kata sandi baru belum sama.';
    }
    setState(() => _error = error);
    if (error != null) return;

    setState(() => _loading = true);
    try {
      await AuthApi.changePassword(currentPassword: _current.text, newPassword: _new.text);
      if (!mounted) return;
      showMessage(context, 'Kata sandi berhasil diganti.');
      context.pop();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: 'Ganti Kata Sandi',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kata sandi baru berlaku untuk login berikutnya. HP Anda tetap terikat ke akun ini.',
            style: AppText.small,
          ),
          const SizedBox(height: 20),
          _PasswordField(label: 'Kata sandi saat ini', hint: 'Masukkan kata sandi saat ini', controller: _current),
          _PasswordField(label: 'Kata sandi baru', hint: 'Minimal 8 karakter', controller: _new),
          _PasswordField(label: 'Ulangi kata sandi baru', hint: 'Ketik ulang kata sandi baru', controller: _confirm),
          if (_error != null) ...[
            Text(_error!, style: AppText.custom(13, FontWeight.w500, AppColors.red)),
            const SizedBox(height: 12),
          ],
          AppButton(label: 'Simpan Kata Sandi', loading: _loading, onPressed: _save),
          const SizedBox(height: 16),
          Center(child: Text('Lupa kata sandi? Hubungi Admin SDM untuk reset.', style: AppText.caption)),
        ],
      ),
    );
  }
}

/// Kolom kata sandi dengan tombol mata (tampil/sembunyi).
class _PasswordField extends StatefulWidget {
  const _PasswordField({required this.label, required this.hint, required this.controller});

  final String label;
  final String hint;
  final TextEditingController controller;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.label, style: AppText.label),
          const SizedBox(height: 8),
          TextField(
            controller: widget.controller,
            obscureText: _obscure,
            decoration: InputDecoration(
              hintText: widget.hint,
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
