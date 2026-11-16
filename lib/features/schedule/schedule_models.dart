/// Jadwal shift satu hari.
class ScheduleDay {
  const ScheduleDay({
    required this.date,
    required this.shiftCode,
    required this.shiftName,
    required this.isOff,
    this.startTime,
    this.endTime,
    this.checkinOpen,
    this.checkinClose,
    this.checkoutOpen,
    this.checkoutClose,
    this.lateToleranceMinutes,
    this.holidayName,
  });

  final DateTime date;
  final String shiftCode; // mis. "P" (Pagi) atau "L" (Libur)
  final String shiftName;
  final bool isOff;

  // Jam dalam format "HH:mm" dari server.
  final String? startTime;
  final String? endTime;
  final String? checkinOpen;
  final String? checkinClose;
  final String? checkoutOpen;
  final String? checkoutClose;
  final int? lateToleranceMinutes;
  final String? holidayName;

  /// "08:00" → "08.00" (gaya penulisan jam Indonesia).
  static String dot(String? hhmm) => (hhmm ?? '--:--').replaceAll(':', '.');

  /// "08.00–16.00"
  String get hours => '${dot(startTime)}–${dot(endTime)}';

  /// "07.30–08.10"
  String get checkinWindow => '${dot(checkinOpen)}–${dot(checkinClose)}';

  /// "16.00–20.00"
  String get checkoutWindow => '${dot(checkoutOpen)}–${dot(checkoutClose)}';

  /// Gabungkan tanggal jadwal dengan jam "HH:mm".
  DateTime? at(String? hhmm) {
    if (hhmm == null) return null;
    final p = hhmm.split(':');
    return DateTime(date.year, date.month, date.day, int.parse(p[0]), int.parse(p[1]));
  }

  factory ScheduleDay.fromJson(Map<String, dynamic> j) => ScheduleDay(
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
    holidayName: j['holiday_name'],
  );
}

/// Hari libur mendatang.
class Holiday {
  const Holiday({required this.date, required this.name, required this.type});

  final DateTime date;
  final String name;
  final String type; // mis. "Libur Nasional", "Cuti Bersama"

  factory Holiday.fromJson(Map<String, dynamic> j) =>
      Holiday(date: DateTime.parse(j['date']), name: j['name'] ?? '', type: j['type'] ?? '');
}

/// Isi GET /mobile/schedules untuk satu rentang tanggal.
class ScheduleRange {
  const ScheduleRange({
    required this.workGroupName,
    required this.locationNames,
    required this.days,
    required this.holidays,
  });

  final String workGroupName;
  final List<String> locationNames;
  final List<ScheduleDay> days;
  final List<Holiday> holidays;

  /// Jadwal untuk tanggal tertentu (null jika di luar rentang).
  ScheduleDay? dayOf(DateTime date) {
    for (final d in days) {
      if (d.date.year == date.year && d.date.month == date.month && d.date.day == date.day) {
        return d;
      }
    }
    return null;
  }

  factory ScheduleRange.fromJson(Map<String, dynamic> j) {
    final group = j['work_group'] as Map<String, dynamic>? ?? {};
    return ScheduleRange(
      workGroupName: group['name'] ?? '-',
      locationNames: (group['locations'] as List? ?? []).map((e) => e.toString()).toList(),
      days: (j['items'] as List? ?? []).map((e) => ScheduleDay.fromJson(e)).toList(),
      holidays: (j['holidays'] as List? ?? []).map((e) => Holiday.fromJson(e)).toList(),
    );
  }
}
