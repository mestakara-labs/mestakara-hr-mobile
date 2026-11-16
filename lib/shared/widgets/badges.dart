import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Warna badge yang dipakai di desain.
enum Tone { green, orange, red, blue, indigo, neutral }

extension ToneColors on Tone {
  Color get foreground => switch (this) {
    Tone.green => AppColors.primary,
    Tone.orange => AppColors.orange,
    Tone.red => AppColors.red,
    Tone.blue => AppColors.blue,
    Tone.indigo => AppColors.indigo,
    Tone.neutral => AppColors.textMuted,
  };

  Color get background => switch (this) {
    Tone.green => AppColors.primarySoft,
    Tone.orange => AppColors.orangeSoft,
    Tone.red => AppColors.redSoft,
    Tone.blue => AppColors.blueSoft,
    Tone.indigo => AppColors.indigoSoft,
    Tone.neutral => AppColors.surfaceSunken,
  };
}

/// Label kecil berbentuk pil, mis. "Dalam area", "Menunggu", "Ditolak".
class StatusPill extends StatelessWidget {
  const StatusPill(this.text, {super.key, this.tone = Tone.green, this.dot = false});

  final String text;
  final Tone tone;

  /// Tampilkan titik di depan teks (mis. "● Online").
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: tone.foreground, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(text, style: AppText.custom(11, FontWeight.w600, tone.foreground)),
        ],
      ),
    );
  }
}

/// Avatar berisi inisial nama, mis. "SR".
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(
    this.initials, {
    super.key,
    this.size = 44,
    this.tone = Tone.green,
    this.solidOrange = false,
  });

  final String initials;
  final double size;
  final Tone tone;

  /// Avatar oranye pekat seperti di header beranda/profil.
  final bool solidOrange;

  @override
  Widget build(BuildContext context) {
    final bg = solidOrange ? const Color(0xFFF58A2B) : tone.background;
    final fg = solidOrange ? AppColors.text : tone.foreground;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: solidOrange ? Border.all(color: Colors.white24, width: 2) : null,
      ),
      child: Text(initials, style: AppText.custom(size * 0.34, FontWeight.w700, fg)),
    );
  }
}
