import '../domain/schedule_entities.dart';

/// JSON API → entity jadwal shift. Satu-satunya tempat nama kolom API dikenal.

ScheduleDay scheduleDayFromJson(Map<String, dynamic> j) => ScheduleDay(
  date: DateTime.parse(j['date']),
  shiftCode: j['shift_code'] ?? '-',
  shiftName: j['shift_name'] ?? '-',
  isOff: j['is_off'] == true,
  startTime: j['start_time'],
  endTime: j['end_time'],
  checkinOpen: j['checkin_open'],
  checkinClose: j['checkin_close'],
  checkoutOpen: j['checkout_open'],
  checkoutClose: j['checkout_close'],
  lateToleranceMinutes: j['late_tolerance_minutes'],
  onTimeUntil: j['on_time_until'],
  holidayName: j['holiday_name'],
);

Holiday holidayFromJson(Map<String, dynamic> j) =>
    Holiday(date: DateTime.parse(j['date']), name: j['name'] ?? '', type: j['type'] ?? '');

ScheduleRange scheduleRangeFromJson(Map<String, dynamic> j) {
  final group = j['work_group'] as Map<String, dynamic>? ?? {};
  return ScheduleRange(
    workGroupName: group['name'] ?? '-',
    locationNames: (group['locations'] as List? ?? []).map((e) => e.toString()).toList(),
    days: (j['items'] as List? ?? []).map((e) => scheduleDayFromJson(e)).toList(),
    holidays: (j['holidays'] as List? ?? []).map((e) => holidayFromJson(e)).toList(),
  );
}
