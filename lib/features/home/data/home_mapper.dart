import '../../../core/formatters.dart';
import '../domain/home_entities.dart';

/// JSON API → entity beranda. Satu-satunya tempat nama kolom API dikenal.

TodayShift todayShiftFromJson(Map<String, dynamic> j) => TodayShift(
  name: j['shift_name'] ?? '',
  startTime: j['start_time'] ?? '',
  endTime: j['end_time'] ?? '',
  checkinOpen: j['checkin_open'] ?? '',
  checkinClose: j['checkin_close'] ?? '',
  checkoutOpen: j['checkout_open'] ?? '',
  checkoutClose: j['checkout_close'] ?? '',
);

TodayClock? todayClockFromJson(Map<String, dynamic>? j) => j == null
    ? null
    : TodayClock(time: parseDate(j['time'])!, label: j['label'] ?? '');

RecentEvent recentEventFromJson(Map<String, dynamic> j) => RecentEvent(
  isClockIn: j['event_type'] == 'clock_in',
  time: parseDate(j['occurred_at'])!,
  locationName: j['location_name'] ?? '',
  label: j['label'] ?? '',
);

/// Isi GET /mobile/today (HOME-01, HOME-08).
TodayInfo todayInfoFromJson(Map<String, dynamic> j, {bool fromCache = false}) {
  final summary = j['month_summary'] as Map<String, dynamic>? ?? {};
  return TodayInfo(
    shift: j['shift'] == null ? null : todayShiftFromJson(j['shift']),
    clockIn: todayClockFromJson(j['clock_in']),
    clockOut: todayClockFromJson(j['clock_out']),
    presentDays: summary['present_days'] ?? 0,
    lateMinutes: summary['late_minutes'] ?? 0,
    outsideArea: summary['outside_area'] ?? 0,
    recentEvents: (j['recent_events'] as List? ?? [])
        .map((e) => recentEventFromJson(e))
        .toList(),
    fromCache: fromCache,
  );
}

/// `items` dari GET /mobile/schedules → "Jadwal Minggu Ini".
List<WeekDay> weekDaysFromJson(Map<String, dynamic> j) => (j['items'] as List)
    .map((e) => WeekDay(
          date: DateTime.parse(e['date']),
          shiftName: e['shift_name'] ?? '',
          isOff: e['is_off'] == true,
          shiftCode: e['shift_code'],
          startTime: e['start_time'],
          endTime: e['end_time'],
          holidayName: e['holiday_name'],
        ))
    .toList();

/// `meta.counts` dari GET /mobile/subordinates.
SubordinateCounts subordinateCountsFromJson(Map<String, dynamic> j) => SubordinateCounts(
  total: j['all'] ?? 0,
  notClockedIn: j['not_clocked_in'] ?? 0,
);
