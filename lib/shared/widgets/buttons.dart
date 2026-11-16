import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Gaya tombol yang tersedia.
enum ButtonKind {
  /// Hijau penuh (aksi utama).
  primary,

  /// Hijau muda (aksi kedua, mis. "Lihat Riwayat Absensi").
  soft,

  /// Putih bergaris merah (mis. "Keluar", "Tolak").
  danger,

  /// Putih bergaris abu.
  outline,
}

/// Tombol standar aplikasi. Tinggi 52, sudut 12.
///
/// Saat [loading] = true tombol menampilkan putaran dan tidak bisa ditekan.
/// Saat [onPressed] = null tombol tampil abu-abu (nonaktif).
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = ButtonKind.primary,
    this.loading = false,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final ButtonKind kind;
  final bool loading;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final (bg, fg, border) = switch (kind) {
      ButtonKind.primary => (AppColors.primary, Colors.white, AppColors.primary),
      ButtonKind.soft => (AppColors.primarySoft, AppColors.primaryDark, AppColors.primarySoft),
      ButtonKind.danger => (AppColors.surface, AppColors.red, const Color(0xFFF2C4C4)),
      ButtonKind.outline => (AppColors.surface, AppColors.text, AppColors.borderStrong),
    };

    return SizedBox(
      height: height,
      width: double.infinity,
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: kind == ButtonKind.primary ? AppColors.disabled : bg,
          disabledForegroundColor: kind == ButtonKind.primary ? Colors.white : fg.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: enabled ? border : Colors.transparent),
          ),
          textStyle: AppText.custom(height < 48 ? 14 : 16, FontWeight.w700),
        ),
        child: loading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 10)],
                  Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                ],
              ),
      ),
    );
  }
}
