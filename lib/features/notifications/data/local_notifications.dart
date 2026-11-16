import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../schedule/domain/schedule_entities.dart';
import '../domain/attendance_reminders.dart';
import '../domain/notifications_entities.dart';
import '../domain/reminder_scheduler.dart';

/// Notifikasi lokal: pengingat absen masuk & pulang (NOTIF-01).
///
/// Kapan pengingat berbunyi ditentukan oleh planAttendanceReminders
/// (domain/attendance_reminders.dart); file ini hanya menyusun teks dan
/// menyerahkannya ke plugin. Dijadwalkan ulang setiap jadwal shift dimuat
/// (lewat [ReminderScheduler], lihat schedule_providers.dart dan home_providers.dart).
///
/// API statis dipertahankan karena [init] dipanggil dari main.dart sebelum
/// ProviderScope ada.
///
/// TODO(push): notifikasi push dari server (NOTIF-02/03/04) memakai
/// firebase_messaging setelah google-services.json tersedia.
class LocalNotifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'attendance_reminder',
      'Pengingat Absen',
      channelDescription: 'Pengingat absen masuk dan pulang sesuai shift',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Dipanggil sekali di main.dart.
  static Future<void> init() async {
    if (kIsWeb) return;
    tzdata.initializeTimeZones();
    final local = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(local.identifier));

    await _plugin.initialize(
      settings: const InitializationSettings(
        // Ikon kecil di status bar: siluet putih mark Mestakara
        // (android/app/src/main/res/drawable-*/ic_notification.png).
        android: AndroidInitializationSettings('@drawable/ic_notification'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    // Android 13+: minta izin menampilkan notifikasi.
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _ready = true;
  }

  /// Ganti semua pengingat dengan jadwal [days] (hanya hari kerja ke depan).
  static Future<void> scheduleShiftReminders(List<ScheduleDay> days) async {
    if (!_ready) return;
    await _plugin.cancelAll();

    var id = 0;
    for (final r in planAttendanceReminders(days, now: DateTime.now())) {
      final day = r.day;
      switch (r.kind) {
        case AttendanceReminderKind.clockIn:
          await _schedule(
            id++,
            r.at,
            'Pengingat absen masuk',
            'Shift ${day.shiftName} mulai ${_dot(day.startTime)}. '
                'Jendela absen masuk dibuka ${_dot(day.checkinOpen)}.',
          );
        case AttendanceReminderKind.clockOut:
          await _schedule(
            id++,
            r.at,
            'Pengingat absen pulang',
            'Shift selesai. Absen pulang sebelum ${_dot(day.checkoutClose)} WIB.',
          );
      }
    }
  }

  static Future<void> _schedule(int id, DateTime at, String title, String body) {
    return _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: _details,
      // Inexact: tidak butuh izin "alarm tepat waktu"; meleset beberapa menit wajar.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: title,
      body: body,
    );
  }
}

/// [ReminderScheduler] untuk fitur lain; meneruskan ke [LocalNotifications].
class LocalReminderScheduler implements ReminderScheduler {
  const LocalReminderScheduler();

  @override
  Future<void> scheduleShiftReminders(List<ScheduleDay> days) =>
      LocalNotifications.scheduleShiftReminders(days);
}

/// "08:00" → "08.00" (gaya penulisan jam Indonesia); null → "--:--".
String _dot(String? hhmm) => (hhmm ?? '--:--').replaceAll(':', '.');
