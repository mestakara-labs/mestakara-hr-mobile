import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../core/local_db.dart';
import '../schedule/data/schedule_repository_impl.dart';

/// Shift hari ini.
class TodayShift {
  const TodayShift({
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.checkinOpen,
    required this.checkinClose,
    required this.checkoutOpen,
    required this.checkoutClose,
  });

  final String name; // "Pagi"
  final String startTime; // "08:00"
  final String endTime;
  final String checkinOpen;
  final String checkinClose;
  final String checkoutOpen;
  final String checkoutClose;

  /// "Pagi · 08.00–16.00"
  String get label => '$name · ${_dot(startTime)}–${_dot(endTime)}';
  String get checkinWindow => '${_dot(checkinOpen)} – ${_dot(checkinClose)}';
  String get checkoutWindow => '${_dot(checkoutOpen)} – ${_dot(checkoutClose)}';

  static String _dot(String hhmm) => hhmm.replaceAll(':', '.');

  factory TodayShift.fromJson(Map<String, dynamic> j) => TodayShift(
    name: j['shift_name'] ?? '',
    startTime: j['start_time'] ?? '',
    endTime: j['end_time'] ?? '',
    checkinOpen: j['checkin_open'] ?? '',
    checkinClose: j['checkin_close'] ?? '',
    checkoutOpen: j['checkout_open'] ?? '',
    checkoutClose: j['checkout_close'] ?? '',
  );
}

/// Absen masuk/pulang yang sudah tercatat di server.
class TodayClock {
  const TodayClock({required this.time, required this.label});
  final DateTime time;
  final String label; // "Tepat waktu"

  static TodayClock? fromJson(Map<String, dynamic>? j) => j == null
      ? null
      : TodayClock(time: parseDate(j['time'])!, label: j['label'] ?? '');
}

/// Aktivitas terakhir di beranda.
class RecentEvent {
  const RecentEvent({
    required this.isClockIn,
    required this.time,
    required this.locationName,
    required this.label,
  });

  final bool isClockIn;
  final DateTime time;
  final String locationName;
  final String label;

  factory RecentEvent.fromJson(Map<String, dynamic> j) => RecentEvent(
    isClockIn: j['event_type'] == 'clock_in',
    time: parseDate(j['occurred_at'])!,
    locationName: j['location_name'] ?? '',
    label: j['label'] ?? '',
  );
}

/// Isi GET /mobile/today (HOME-01, HOME-08).
class TodayInfo {
  const TodayInfo({
    required this.shift,
    required this.clockIn,
    required this.clockOut,
    required this.presentDays,
    required this.lateMinutes,
    required this.outsideArea,
    required this.recentEvents,
    required this.fromCache,
  });

  final TodayShift? shift; // null = libur
  final TodayClock? clockIn;
  final TodayClock? clockOut;
  final int presentDays;
  final int lateMinutes;
  final int outsideArea;
  final List<RecentEvent> recentEvents;

  /// true jika data diambil dari cache (offline).
  final bool fromCache;

  factory TodayInfo.fromJson(Map<String, dynamic> j, {bool fromCache = false}) {
    final summary = j['month_summary'] as Map<String, dynamic>? ?? {};
    return TodayInfo(
      shift: j['shift'] == null ? null : TodayShift.fromJson(j['shift']),
      clockIn: TodayClock.fromJson(j['clock_in']),
      clockOut: TodayClock.fromJson(j['clock_out']),
      presentDays: summary['present_days'] ?? 0,
      lateMinutes: summary['late_minutes'] ?? 0,
      outsideArea: summary['outside_area'] ?? 0,
      recentEvents: (j['recent_events'] as List? ?? [])
          .map((e) => RecentEvent.fromJson(e))
          .toList(),
      fromCache: fromCache,
    );
  }
}

/// Satu hari di "Jadwal Minggu Ini".
class WeekDay {
  const WeekDay({required this.date, required this.shiftName, required this.isOff});
  final DateTime date;
  final String shiftName;
  final bool isOff;
}

/// Ringkasan bawahan untuk beranda atasan (sudah/belum diabsen hari ini).
class SubordinateCounts {
  const SubordinateCounts({required this.total, required this.notClockedIn});
  final int total;
  final int notClockedIn;
  int get clockedIn => total - notClockedIn;
}

class HomeApi {
  /// GET /mobile/today — jika offline, pakai data terakhir.
  static Future<TodayInfo> today() async {
    try {
      final res = await Api.dio.get('/mobile/today');
      final data = res.data['data'] as Map<String, dynamic>;
      await LocalDb.saveCache('today', data);
      return TodayInfo.fromJson(data);
    } catch (e) {
      final cached = await LocalDb.readCache('today');
      if (cached == null) rethrow;
      return TodayInfo.fromJson(cached, fromCache: true);
    }
  }

  /// GET /mobile/schedules untuk Senin–Minggu pekan ini.
  static Future<List<WeekDay>> thisWeek() async {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    final key = 'schedule_week_${Fmt.apiDate(monday)}';

    final json = await cachedFetch(key, () async {
      final res = await Api.dio.get(
        '/mobile/schedules',
        queryParameters: {'from': Fmt.apiDate(monday), 'to': Fmt.apiDate(sunday)},
      );
      return res.data['data'];
    });

    return (json['items'] as List)
        .map((e) => WeekDay(
              date: DateTime.parse(e['date']),
              shiftName: e['shift_name'] ?? '',
              isOff: e['is_off'] == true,
            ))
        .toList();
  }

  /// GET /mobile/subordinates — hanya dibaca jumlahnya (meta.counts).
  static Future<SubordinateCounts> subordinateCounts() async {
    final json = await cachedFetch('subordinate_counts', () async {
      final res = await Api.dio.get('/mobile/subordinates', queryParameters: {'page': 1});
      return res.data['meta']['counts'];
    });
    return SubordinateCounts(
      total: json['all'] ?? 0,
      notClockedIn: json['not_clocked_in'] ?? 0,
    );
  }
}

final todayProvider = FutureProvider.autoDispose<TodayInfo>((ref) => HomeApi.today());
final weekScheduleProvider = FutureProvider.autoDispose<List<WeekDay>>((ref) => HomeApi.thisWeek());
final subordinateCountsProvider =
    FutureProvider.autoDispose<SubordinateCounts>((ref) => HomeApi.subordinateCounts());

/// Menjadwalkan pengingat absen masuk/pulang 14 hari ke depan (NOTIF-01).
/// Dipanggil sekali saat beranda dibuka oleh pengguna yang absen sendiri.
final shiftRemindersProvider = FutureProvider.autoDispose<void>((ref) async {
  final now = DateTime.now();
  final range = (await ref.watch(scheduleRepositoryProvider).range(now, now.add(const Duration(days: 14))))
      .valueOrThrow;
  await ref.read(reminderSchedulerProvider).scheduleShiftReminders(range.days);
});
