import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../core/local_db.dart';
import '../notifications/local_notifications.dart';
import 'schedule_models.dart';

/// Jadwal shift (SCH-01). Disimpan di HP untuk dipakai saat offline (SYNC-06).
class ScheduleApi {
  /// GET /mobile/schedules?from=yyyy-MM-dd&to=yyyy-MM-dd
  static Future<ScheduleRange> range(DateTime from, DateTime to) async {
    final f = Fmt.apiDate(from);
    final t = Fmt.apiDate(to);
    final json = await cachedFetch('schedules_${f}_$t', () async {
      final res = await Api.dio.get('/mobile/schedules', queryParameters: {'from': f, 'to': t});
      return res.data['data'];
    });
    return ScheduleRange.fromJson(json);
  }

  /// Jadwal satu hari (dipakai layar absen bawahan untuk jendela absen).
  static Future<ScheduleDay?> day(DateTime date) async {
    final result = await range(date, date);
    return result.dayOf(date);
  }
}

/// Rentang kalender untuk bulan [month]: dari Senin minggu pertama sampai
/// Minggu minggu terakhir (agar tanggal bulan sebelah ikut tampil).
({DateTime from, DateTime to}) calendarRange(DateTime month) {
  final first = DateTime(month.year, month.month, 1);
  final last = DateTime(month.year, month.month + 1, 0);
  return (
    from: first.subtract(Duration(days: first.weekday - 1)),
    to: last.add(Duration(days: 7 - last.weekday)),
  );
}

/// Jadwal satu bulan kalender. Kunci: "yyyy-MM".
final monthScheduleProvider = FutureProvider.family<ScheduleRange, String>((ref, month) async {
  final range = calendarRange(DateTime.parse('$month-01'));
  final result = await ScheduleApi.range(range.from, range.to);

  // Jadwalkan ulang pengingat absen dari jadwal terbaru (NOTIF-01).
  await LocalNotifications.scheduleShiftReminders(result.days);
  return result;
});
