import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/profile_entities.dart';
import '../profile_providers.dart';

/// Layar "Ganti Kata Sandi" (AUTH-12).
///
/// Alur: isi 3 kolom → cek di HP (minimal 8 karakter & sama) →
/// kirim ke server → kembali ke Profil.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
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

  /// Aturan isian ada di use case ChangePassword (domain); pesan
  /// kesalahan ditampilkan di bawah kolom, bukan snackbar.
  Future<void> _save() async {
    setState(() {
      _error = null;
      _loading = true;
    });
    final result = await ref.read(profileActionsProvider).changePassword(
      PasswordChange(
        currentPassword: _current.text,
        newPassword: _new.text,
        confirmation: _confirm.text,
      ),
    );
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Ok():
        showMessage(context, 'Kata sandi berhasil diganti.');
        context.pop();
      case Err(:final failure):
        setState(() => _error = failure.message);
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
          Center(child: Text('Lupa kata sandi? Hubungi Superadmin untuk reset.', style: AppText.caption)),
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
