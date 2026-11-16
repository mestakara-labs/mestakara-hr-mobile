import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/formatters.dart';
import '../../../shared/widgets/widgets.dart';
import '../../../app/providers.dart';
import '../../wellbeing/domain/wellbeing_entities.dart';
import '../../wellbeing/presentation/wellbeing_labels.dart';
import '../widgets/status_hero.dart';

/// Status pengiriman absen setelah tombol absen ditekan.
enum SendStatus {
  /// Diterima server.
  sent,

  /// Tersimpan di HP, menunggu sinyal.
  waiting,

  /// Ditolak server (mis. sudah absen, periode dikunci).
  rejected,
}

/// Data yang dikirim ClockScreen ke layar hasil (ATT-08, MOOD-06).
class ClockOutcome {
  const ClockOutcome({
    required this.isClockIn,
    required this.time,
    required this.status,
    required this.isOffline,
    required this.locationLabel,
    this.shiftLabel,
    this.attendanceLabel,
    this.rejectReason,
    this.mood,
    this.noteCount = 0,
    this.isFieldDuty = false,
    this.checkoutWindow,
  });

  final bool isClockIn;
  final DateTime time;
  final SendStatus status;
  final bool isOffline;
  final String locationLabel; // "Kebun Blok A · dalam area"
  final String? shiftLabel; // "Pagi · 08.00–16.00"
  final String? attendanceLabel; // dari server: "Tepat waktu"
  final String? rejectReason;
  final Mood? mood;
  final int noteCount;
  final bool isFieldDuty;
  final String? checkoutWindow; // "16.00 – 20.00", untuk info setelah absen masuk
}

/// Layar "Absen Berhasil – Terkirim" / "Tersimpan – Menunggu Sinyal" / ditolak.
class ClockResultScreen extends ConsumerWidget {
  const ClockResultScreen({super.key, required this.outcome});

  final ClockOutcome outcome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final o = outcome;
    final kind = o.isClockIn ? 'Masuk' : 'Pulang';

    final (colors, icon, title) = switch (o.status) {
      SendStatus.sent => (
        const [Color(0xFF116E33), Color(0xFF1E9A4C)],
        Icons.check,
        'Absen $kind Berhasil',
      ),
      SendStatus.waiting => (
        const [Color(0xFF1B3C5A), Color(0xFF2B6A7E)],
        Icons.cloud_upload_outlined,
        'Absen $kind Tersimpan',
      ),
      SendStatus.rejected => (
        const [Color(0xFF7A1F1F), Color(0xFFB23A3A)],
        Icons.close,
        'Absen $kind Ditolak',
      ),
    };

    final moodText = o.mood == null
        ? 'Tidak diisi'
        : '${o.mood!.emoji} ${o.mood!.label} · ${o.noteCount} pesan';

    final rows = <Widget>[
      if (o.status != SendStatus.sent) InfoRow('Jenis', 'Absen ${kind.toLowerCase()}'),
      if (o.status == SendStatus.sent && o.shiftLabel != null) InfoRow('Shift', o.shiftLabel!),
      if (o.status == SendStatus.sent)
        InfoRow('Kehadiran', '',
            valueWidget: StatusPill(o.attendanceLabel ?? 'Tercatat',
                tone: (o.attendanceLabel ?? '').startsWith('Terlambat') ? Tone.orange : Tone.green)),
      InfoRow('Tanda', '',
          valueWidget: Wrap(spacing: 4, children: [
            if (o.isOffline) const StatusPill('Offline', tone: Tone.orange),
            if (o.isFieldDuty) const StatusPill('Dinas luar', tone: Tone.indigo),
            if (!o.isOffline && !o.isFieldDuty) const StatusPill('Tidak ada', tone: Tone.neutral),
          ])),
      switch (o.status) {
        SendStatus.sent => const InfoRow('Status kirim', '✓ Terkirim ke server', valueColor: AppColors.primary),
        SendStatus.waiting => const InfoRow('Status kirim', 'Menunggu sinyal', valueColor: AppColors.orange),
        SendStatus.rejected => InfoRow('Status kirim', o.rejectReason ?? 'Ditolak', valueColor: AppColors.red),
      },
      InfoRow('Sumber waktu', o.isOffline ? 'Jam HP (offline)' : 'Waktu server'),
      InfoRow('Mood · Curhat', moodText),
      InfoRow('Lokasi', o.locationLabel),
    ];

    final bannerText = switch (o.status) {
      SendStatus.sent => o.isClockIn && o.checkoutWindow != null
          ? 'Absen pulang dibuka dan ditutup pada jendela ${o.checkoutWindow} WIB.'
          : o.isFieldDuty
              ? 'Absen dinas luar menunggu persetujuan atasan dan ditinjau Admin SDM.'
              : 'Terima kasih. Absen Anda sudah tercatat.',
      SendStatus.waiting =>
        'Absen tersimpan aman di HP dan dikirim otomatis saat sinyal kembali. '
            'Jangan hapus aplikasi sebelum absen terkirim.',
      SendStatus.rejected =>
        'Absen tidak dicatat server. Hubungi Admin SDM untuk koreksi bila perlu.',
    };

    return StatusHeroPage(
      colors: colors,
      icon: icon,
      title: title,
      bigText: Fmt.time(o.time),
      caption: '${Fmt.dayDate(o.time)} · ${o.isOffline ? 'jam HP' : 'WIB'}',
      card: PersonDetailCard(user: user, rows: rows),
      banner: InfoBanner(bannerText,
          color: o.status == SendStatus.rejected ? AppColors.red : AppColors.blue,
          background: o.status == SendStatus.rejected ? AppColors.redSoft : AppColors.blueSoft),
      buttons: [
        AppButton(label: 'Kembali ke Beranda', onPressed: () => context.go('/home')),
        o.status == SendStatus.waiting || o.status == SendStatus.rejected
            ? AppButton(
                label: 'Lihat Absen Tertunda',
                kind: ButtonKind.soft,
                onPressed: () => context.go('/pending'),
              )
            : AppButton(
                label: 'Lihat Riwayat Absensi',
                kind: ButtonKind.soft,
                onPressed: () => context.go('/history'),
              ),
      ],
    );
  }
}
