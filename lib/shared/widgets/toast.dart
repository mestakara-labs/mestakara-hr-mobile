import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Jenis toast, sama dengan `toast.success/error/warning/info` di web.
enum ToastType { normal, success, error, warning, info }

/// Pesan singkat di bawah layar, tampilannya sama dengan toast aplikasi web
/// (@mestakara/ui `sonner`, mode `richColors`): kartu radius 12, latar &
/// teks warna status, garis tipis, bayangan Elevation/2, hilang setelah
/// 4 detik dan bisa diusap untuk ditutup.
///
///   showToast(context, 'Kata sandi berhasil diganti.', type: ToastType.success);
///   showToast(context, 'Periode gagal dikunci', type: ToastType.error,
///       description: 'Masih ada absen yang belum diverifikasi.');
void showToast(
  BuildContext context,
  String title, {
  ToastType type = ToastType.normal,
  String? description,
  Duration duration = const Duration(seconds: 4),
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        // SnackBar hanya wadah: tampilan kartu sepenuhnya dari [ToastCard].
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        clipBehavior: Clip.none, // agar bayangan kartu tidak terpotong
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        duration: duration,
        dismissDirection: DismissDirection.horizontal,
        content: ToastCard(title: title, type: type, description: description),
      ),
    );
}

/// Pesan singkat untuk hasil aksi. `error: true` = toast error, selain itu
/// toast sukses (seperti `toast.success` di web). Untuk info/peringatan,
/// isi [type].
void showMessage(
  BuildContext context,
  String message, {
  bool error = false,
  ToastType? type,
  String? description,
}) => showToast(
  context,
  message,
  type: type ?? (error ? ToastType.error : ToastType.success),
  description: description,
);

/// Kartu toast. Dipisah dari [showToast] agar mudah dites & dipratinjau.
class ToastCard extends StatelessWidget {
  const ToastCard({
    super.key,
    required this.title,
    this.type = ToastType.normal,
    this.description,
  });

  final String title;
  final ToastType type;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border, icon) = _style(type);
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
          boxShadow: AppShadows.elevation2,
        ),
        child: Row(
          crossAxisAlignment: description == null
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: fg),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Label/M (14/20, semibold).
                  Text(
                    title,
                    style: AppText.custom(14, FontWeight.w600, fg).copyWith(height: 20 / 14),
                  ),
                  if (description != null) ...[
                    const SizedBox(height: 2),
                    // Body/S (12/16), sedikit transparan seperti di web.
                    Text(
                      description!,
                      style: AppText.custom(12, FontWeight.w400, fg.withValues(alpha: 0.9))
                          .copyWith(height: 16 / 12),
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

  /// (latar, teks & ikon, garis, ikon) per jenis — token status design system.
  static (Color, Color, Color, IconData?) _style(ToastType type) => switch (type) {
    ToastType.normal => (AppColors.surface, AppColors.text, AppColors.borderDefault, null),
    ToastType.success => (
      AppColors.primarySoft,
      AppColors.successText,
      AppColors.primarySoft,
      Icons.check_circle_outline_rounded,
    ),
    ToastType.error => (
      AppColors.redSoft,
      AppColors.dangerText,
      AppColors.redSoft,
      Icons.dangerous_outlined,
    ),
    ToastType.warning => (
      AppColors.orangeSoft,
      AppColors.warningText,
      AppColors.orangeSoft,
      Icons.warning_amber_rounded,
    ),
    ToastType.info => (
      AppColors.infoSoft,
      AppColors.infoText,
      AppColors.infoSoft,
      Icons.info_outline_rounded,
    ),
  };
}
