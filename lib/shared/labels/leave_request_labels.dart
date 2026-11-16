import '../../core/formatters.dart';
import '../../features/leave/domain/leave_entities.dart';
import '../widgets/badges.dart';

/// Teks & warna tampilan untuk [LeaveRequest].
///
/// Dipakai bersama oleh fitur izin & cuti dan fitur persetujuan, karena itu
/// diletakkan di lib/shared/ (fitur hanya boleh import `domain/` fitur lain).
extension LeaveRequestLabels on LeaveRequest {
  /// "Cuti Tahunan · 3 hari" atau "Izin Sakit · 1 hari".
  String get title {
    final name = isLeave ? type : 'Izin $type';
    final duration = allDay ? '$durationDays hari' : '$durationHours jam';
    return '$name · $duration';
  }

  /// "11 – 13 Nov 2026" atau "15 Okt 2026 · 08.00 – 10.00".
  String get periodLabel {
    if (!allDay && startTime != null) {
      return '${Fmt.date(startDate)} · ${_dot(startTime!)} – ${_dot(endTime ?? '')}';
    }
    return dateRangeLabel(startDate, endDate);
  }

  String get statusLabel => switch (status) {
    'pending' => 'Menunggu',
    'approved' => 'Disetujui',
    'rejected' => 'Ditolak',
    _ => 'Dibatalkan',
  };

  Tone get statusTone => switch (status) {
    'pending' => Tone.orange,
    'approved' => Tone.green,
    'rejected' => Tone.red,
    _ => Tone.neutral,
  };
}

/// "11 – 13 Nov 2026", "30 Okt – 2 Nov 2026", atau "5 Nov 2026".
String dateRangeLabel(DateTime start, DateTime end) {
  if (start.year == end.year && start.month == end.month) {
    return start.day == end.day
        ? Fmt.date(start)
        : '${start.day} – ${Fmt.date(end)}';
  }
  final startText = start.year == end.year
      ? Fmt.date(start).replaceAll(' ${start.year}', '')
      : Fmt.date(start);
  return '$startText – ${Fmt.date(end)}';
}

/// '08:00' → '08.00'
String _dot(String hhmm) => hhmm.replaceAll(':', '.');
