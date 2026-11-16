import '../../features/schedule/domain/schedule_entities.dart';

/// Teks tampilan untuk [ScheduleDay].
///
/// Dipakai oleh layar jadwal shift dan layar absen bawahan (jendela absen),
/// karena itu berada di lib/shared/.
extension ScheduleDayLabels on ScheduleDay {
  /// "08:00" → "08.00" (gaya penulisan jam Indonesia).
  static String dot(String? hhmm) => (hhmm ?? '--:--').replaceAll(':', '.');

  /// "08.00–16.00"
  String get hours => '${dot(startTime)}–${dot(endTime)}';

  /// "07.30–08.10"
  String get checkinWindow => '${dot(checkinOpen)}–${dot(checkinClose)}';

  /// "16.00–20.00"
  String get checkoutWindow => '${dot(checkoutOpen)}–${dot(checkoutClose)}';
}
