import '../../schedule/domain/schedule_entities.dart';
import 'notifications_entities.dart';

/// Berapa hari ke depan pengingat dijadwalkan.
const reminderDaysAhead = 7;

/// Aturan pengingat absen (NOTIF-01), dipisah dari plugin notifikasi agar
/// bisa dites tanpa HP:
///
/// - Pengingat masuk  : saat jendela absen masuk dibuka (mis. 07.30).
/// - Pengingat pulang : saat shift selesai (mis. 16.00).
/// - Hanya hari kerja, hanya waktu setelah [now] dan sebelum
///   [now] + [reminderDaysAhead] hari.
///
/// Urutan hasil = urutan [days], masuk sebelum pulang; urutan ini menentukan
/// id notifikasi, jadi jangan diubah.
List<AttendanceReminder> planAttendanceReminders(
  List<ScheduleDay> days, {
  required DateTime now,
}) {
  final limit = now.add(const Duration(days: reminderDaysAhead));
  bool upcoming(DateTime? t) => t != null && t.isAfter(now) && t.isBefore(limit);

  final reminders = <AttendanceReminder>[];
  for (final day in days.where((d) => !d.isOff)) {
    final clockIn = day.at(day.checkinOpen);
    final clockOut = day.at(day.endTime);
    if (upcoming(clockIn)) {
      reminders.add(AttendanceReminder(kind: AttendanceReminderKind.clockIn, at: clockIn!, day: day));
    }
    if (upcoming(clockOut)) {
      reminders.add(AttendanceReminder(kind: AttendanceReminderKind.clockOut, at: clockOut!, day: day));
    }
  }
  return reminders;
}
