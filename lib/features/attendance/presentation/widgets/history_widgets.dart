import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/attendance_entities.dart';

/// Warna untuk kode kehadiran.
Tone toneForCode(String code) => switch (code) {
  'K' => Tone.green,
  'I' => Tone.blue,
  'S' => Tone.orange,
  'C' => Tone.indigo,
  'M' => Tone.red,
  _ => Tone.neutral,
};

/// Pil tanda absen: luar area, offline, oleh atasan, dinas luar.
Widget flagPill(String flag) => switch (flag) {
  'outside_area' => const StatusPill('Di luar area', tone: Tone.orange),
  'offline' => const StatusPill('Offline', tone: Tone.blue),
  'by_supervisor' => const StatusPill('Oleh atasan', tone: Tone.indigo),
  'field_duty' => const StatusPill('Dinas luar', tone: Tone.indigo),
  _ => StatusPill(flag, tone: Tone.neutral),
};

/// Teks status kirim (HIST-02).
Widget syncText(SyncState s) => switch (s) {
  SyncState.sent => Text('✓ Terkirim', style: AppText.custom(12, FontWeight.w500, AppColors.primary)),
  SyncState.waiting => Text('⏳ Menunggu', style: AppText.custom(12, FontWeight.w500, AppColors.orange)),
  SyncState.rejected => Text('✕ Ditolak', style: AppText.custom(12, FontWeight.w500, AppColors.red)),
  SyncState.none => const SizedBox.shrink(),
};

/// Kartu ringkasan bulan: tingkat hadir + jumlah per kode.
class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key, required this.summary});

  final HistorySummary summary;

  @override
  Widget build(BuildContext context) {
    const codes = [
      ('K', 'Kerja'),
      ('I', 'Izin'),
      ('S', 'Sakit'),
      ('C', 'Cuti'),
      ('M', 'Mangkir'),
      ('L', 'Libur'),
    ];
    final rate = summary.attendanceRate.toStringAsFixed(1).replaceAll('.', ',');

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tingkat hadir', style: AppText.small),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: Text('$rate%', style: AppText.display(30, AppColors.primary))),
              Text('${summary.workedDays} hari K dari ${summary.activeDays} hari aktif', style: AppText.small),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (summary.attendanceRate / 100).clamp(0, 1),
              minHeight: 6,
              color: AppColors.primary,
              backgroundColor: AppColors.surfaceSunken,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (code, label) in codes)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: toneForCode(code).background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Text('${summary.counts[code] ?? 0}',
                            style: AppText.custom(16, FontWeight.w700, toneForCode(code).foreground)),
                        Text(label, style: AppText.custom(10, FontWeight.w500, toneForCode(code).foreground)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text('Luar area: ${summary.outsideArea} · Offline: ${summary.offline}', style: AppText.caption),
              ),
              Text('Oleh atasan: ${summary.bySupervisor}', style: AppText.caption),
            ],
          ),
        ],
      ),
    );
  }
}

/// Satu baris hari di daftar riwayat.
class DayTile extends StatelessWidget {
  const DayTile({super.key, required this.day, this.onTap});

  final HistoryDay day;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final muted = day.isOff;
    final String title;
    if (day.hasClock) {
      title = '${Fmt.time(day.clockIn)} – ${Fmt.time(day.clockOut)}';
    } else if (day.isOff) {
      title = day.note ?? 'Hari libur';
    } else {
      title = 'Tidak masuk kerja';
    }

    return AppCard(
      onTap: onTap,
      color: muted ? AppColors.surfaceSunken : AppColors.surface,
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Text(Fmt.weekdayShort(day.date), style: AppText.caption),
                Text('${day.date.day}', style: AppText.custom(20, FontWeight.w700, muted ? AppColors.textMuted : AppColors.text)),
              ],
            ),
          ),
          Container(width: 1, height: 40, color: AppColors.border, margin: const EdgeInsets.symmetric(horizontal: 12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.custom(14, FontWeight.w700, muted ? AppColors.textMuted : AppColors.text)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusPill('${day.code} · ${day.codeLabel}', tone: toneForCode(day.code)),
                    for (final f in day.flags) flagPill(f),
                    if (day.lateMinutes > 0) StatusPill('Terlambat ${day.lateMinutes} mnt', tone: Tone.orange),
                    if (!day.hasClock && !day.isOff && day.note != null) Text(day.note!, style: AppText.caption),
                    syncText(day.sync),
                  ],
                ),
              ],
            ),
          ),
          if (onTap != null) const Icon(Icons.chevron_right, color: AppColors.textSubtle),
        ],
      ),
    );
  }
}
