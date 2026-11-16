import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../schedule/schedule_models.dart';

/// Notifikasi lokal: pengingat absen masuk & pulang (NOTIF-01).
///
/// - Pengingat masuk  : saat jendela absen masuk dibuka (mis. 07.30).
/// - Pengingat pulang : saat shift selesai (mis. 16.00).
/// Dijadwalkan ulang setiap jadwal shift dimuat (lihat schedule_api.dart).
///
/// TODO(push): notifikasi push dari server (NOTIF-02/03/04) memakai
/// firebase_messaging setelah google-services.json tersedia.
class LocalNotifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// Berapa hari ke depan pengingat dijadwalkan.
  static const _daysAhead = 7;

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

    final now = DateTime.now();
    final limit = now.add(const Duration(days: _daysAhead));
    var id = 0;
    for (final day in days.where((d) => !d.isOff)) {
      final clockIn = day.at(day.checkinOpen);
      final clockOut = day.at(day.endTime);
      if (clockIn != null && clockIn.isAfter(now) && clockIn.isBefore(limit)) {
        await _schedule(
          id++,
          clockIn,
          'Pengingat absen masuk',
          'Shift ${day.shiftName} mulai ${ScheduleDay.dot(day.startTime)}. '
              'Jendela absen masuk dibuka ${ScheduleDay.dot(day.checkinOpen)}.',
        );
      }
      if (clockOut != null && clockOut.isAfter(now) && clockOut.isBefore(limit)) {
        await _schedule(
          id++,
          clockOut,
          'Pengingat absen pulang',
          'Shift selesai. Absen pulang sebelum ${ScheduleDay.dot(day.checkoutClose)} WIB.',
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
