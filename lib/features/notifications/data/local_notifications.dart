import 'dart:async';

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
/// Push dari server (NOTIF-02/03/04) yang tiba saat aplikasi terbuka juga
/// ditampilkan lewat sini ([showPush]); lihat push_listener.dart.
class LocalNotifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static final _readyCompleter = Completer<void>();

  /// Selesai setelah [init] berhasil (init tidak di-await di main.dart).
  static Future<void> get whenReady => _readyCompleter.future;

  /// Notifikasi push yang ditampilkan di sini diketuk; payload = rute.
  /// Diisi PushListener.
  static void Function(String? payload)? onTap;

  static const _pushDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'server_notice',
      'Pemberitahuan',
      channelDescription: 'Persetujuan izin & lembur, slip upah, dan kabar lain dari kantor',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Tampilkan push yang tiba saat aplikasi terbuka. [route] dibuka saat
  /// notifikasi diketuk.
  static Future<void> showPush({
    required int id,
    String? title,
    String? body,
    String? route,
  }) async {
    if (!_ready) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _pushDetails,
      payload: route,
    );
  }

  /// Rute notifikasi lokal yang membuka aplikasi dari keadaan tertutup.
  static Future<String?> launchPayload() async {
    if (!_ready) return null;
    final details = await _plugin.getNotificationAppLaunchDetails();
    return (details?.didNotificationLaunchApp ?? false)
        ? details?.notificationResponse?.payload
        : null;
  }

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
      onDidReceiveNotificationResponse: (r) => onTap?.call(r.payload),
    );
    // Android 13+: minta izin menampilkan notifikasi.
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _ready = true;
    if (!_readyCompleter.isCompleted) _readyCompleter.complete();
  }

  /// Ganti semua pengingat dengan jadwal [days] (hanya hari kerja ke depan).
  static Future<void> scheduleShiftReminders(List<ScheduleDay> days) async {
    if (!_ready) return;
    // Hanya yang terjadwal: notifikasi push yang sedang tampil tidak ikut hilang.
    await _plugin.cancelAllPendingNotifications();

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
