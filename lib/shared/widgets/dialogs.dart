import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Warna ikon di atas judul dialog (lingkaran lembut, seperti
/// `AlertDialogMedia` di @mestakara/ui).
enum DialogTone { success, warning, danger, info }

/// Gaya tombol dialog (design system: Button Primary / Destructive / Outline).
enum DialogButtonKind { primary, destructive, outline }

/// Satu tombol di bagian bawah dialog.
class DialogAction {
  const DialogAction(this.label, {required this.onPressed, this.kind = DialogButtonKind.primary});

  final String label;
  final VoidCallback onPressed;
  final DialogButtonKind kind;
}

/// Minta konfirmasi untuk aksi penting, mis. "Batalkan pengajuan?".
/// Mengembalikan true bila pengguna memilih [confirmLabel].
///
/// Seperti Alert Dialog design system: tidak tertutup bila latar diketuk,
/// pengguna harus memilih. [destructive] = tombol merah untuk aksi berbahaya.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  String cancelLabel = 'Batal',
  bool destructive = false,
  IconData? icon,
  DialogTone tone = DialogTone.danger,
}) async {
  final ok = await showAppDialog<bool>(
    context,
    dismissible: false,
    builder: (ctx) => AppDialog(
      icon: icon,
      tone: tone,
      title: title,
      message: message,
      actions: [
        DialogAction(
          confirmLabel,
          kind: destructive ? DialogButtonKind.destructive : DialogButtonKind.primary,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
        DialogAction(
          cancelLabel,
          kind: DialogButtonKind.outline,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Informasi dengan satu tombol tutup, mis. "Bantuan".
/// Boleh ditutup dengan mengetuk latar (seperti Dialog design system).
Future<void> showInfoDialog(
  BuildContext context, {
  required String title,
  required String message,
  String closeLabel = 'Tutup',
  IconData? icon,
  DialogTone tone = DialogTone.info,
}) => showAppDialog<void>(
  context,
  builder: (ctx) => AppDialog(
    icon: icon,
    tone: tone,
    title: title,
    message: message,
    actions: [
      DialogAction(
        closeLabel,
        kind: DialogButtonKind.outline,
        onPressed: () => Navigator.of(ctx).pop(),
      ),
    ],
  ),
);

/// Membuka dialog dengan latar gelap bg/inverse 50% dan animasi muncul
/// pudar + membesar dari 95% (200 ms), sama dengan design system.
Future<T?> showAppDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: dismissible,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: AppColors.scrim,
  transitionDuration: const Duration(milliseconds: 200),
  pageBuilder: (ctx, _, _) => builder(ctx),
  transitionBuilder: (_, animation, _, child) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween(begin: 0.95, end: 1.0).animate(curved),
        child: child,
      ),
    );
  },
);

/// Kotak dialog design system (Alert Dialog, tampilan ponsel):
/// radius xl 24, padding 24, jarak 16, bayangan Elevation/3; ikon dalam
/// lingkaran 56, judul Heading/H3, deskripsi Body/M — rata tengah; tombol
/// selebar dialog, tombol utama di atas.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    this.message,
    this.content,
    this.icon,
    this.tone = DialogTone.info,
    this.actions = const [],
  });

  final String title;
  final String? message;

  /// Isi tambahan di bawah deskripsi (opsional).
  final Widget? content;
  final IconData? icon;
  final DialogTone tone;
  final List<DialogAction> actions;

  @override
  Widget build(BuildContext context) {
    final (iconColor, iconBg) = _toneColors(tone);
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16), // lebar maks = layar - 2×16
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 512),
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppShadows.elevation3,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (icon != null) ...[
                        Center(
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                            child: Icon(icon, size: 28, color: iconColor),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      // Heading/H3 (18/26, semibold).
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: AppText.custom(18, FontWeight.w600, AppColors.text)
                            .copyWith(height: 26 / 18),
                      ),
                      if (message != null) ...[
                        const SizedBox(height: 6),
                        // Body/M (14/20), text/secondary.
                        Text(
                          message!,
                          textAlign: TextAlign.center,
                          style: AppText.custom(14, FontWeight.w400, AppColors.textMuted)
                              .copyWith(height: 20 / 14),
                        ),
                      ],
                      if (content != null) ...[const SizedBox(height: 16), content!],
                      if (actions.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        for (final (i, a) in actions.indexed) ...[
                          if (i > 0) const SizedBox(height: 8),
                          DialogButton(a),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static (Color, Color) _toneColors(DialogTone tone) => switch (tone) {
    DialogTone.success => (AppColors.primary, AppColors.primarySoft),
    DialogTone.warning => (AppColors.orange, AppColors.orangeSoft),
    DialogTone.danger => (AppColors.red, AppColors.redSoft),
    DialogTone.info => (AppColors.info, AppColors.infoSoft),
  };
}

/// Tombol dialog: tinggi 40 (Button Large — nyaman disentuh di ponsel),
/// radius 12, teks Label/M.
class DialogButton extends StatelessWidget {
  const DialogButton(this.action, {super.key});

  final DialogAction action;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = switch (action.kind) {
      DialogButtonKind.primary => (AppColors.primary, Colors.white, BorderSide.none),
      DialogButtonKind.destructive => (AppColors.red, Colors.white, BorderSide.none),
      DialogButtonKind.outline => (
        Colors.transparent,
        AppColors.text,
        const BorderSide(color: AppColors.borderButton, width: 1.5),
      ),
    };
    return SizedBox(
      height: 40,
      child: TextButton(
        onPressed: action.onPressed,
        style: TextButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          overlayColor: action.kind == DialogButtonKind.outline ? AppColors.text : Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: side),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          textStyle: AppText.custom(14, FontWeight.w600).copyWith(height: 20 / 14),
        ),
        child: Text(action.label),
      ),
    );
  }
}
