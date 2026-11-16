import '../../schedule/domain/schedule_entities.dart';

/// Satu notifikasi dari server.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
  });

  final String id;

  /// Jenis, mis. reminder_clock_in, reminder_clock_out, period_lock,
  /// sync_success, correction.
  final String type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;

  AppNotification markRead() => AppNotification(
    id: id,
    type: type,
    title: title,
    body: body,
    createdAt: createdAt,
    isRead: true,
  );
}

enum AttendanceReminderKind { clockIn, clockOut }

/// Satu pengingat absen lokal (NOTIF-01) yang akan dijadwalkan di HP.
///
/// Hanya memuat KAPAN dan UNTUK SHIFT APA; teks notifikasi disusun di
/// lapisan data (data/local_notifications.dart).
class AttendanceReminder {
  const AttendanceReminder({required this.kind, required this.at, required this.day});

  final AttendanceReminderKind kind;
  final DateTime at;
  final ScheduleDay day;
}
