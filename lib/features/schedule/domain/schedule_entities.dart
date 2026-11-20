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
    this.onTimeUntil,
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

  /// Batas tepat waktu (mulai + toleransi), mis. "08:10". Jendela masuk
  /// sendiri berakhir di [checkinClose] (selesai shift).
  final String? onTimeUntil;
  final String? holidayName;

  /// Gabungkan tanggal jadwal dengan jam "HH:mm".
  DateTime? at(String? hhmm) {
    if (hhmm == null) return null;
    final p = hhmm.split(':');
    return DateTime(date.year, date.month, date.day, int.parse(p[0]), int.parse(p[1]));
  }
}

/// Hari libur mendatang.
class Holiday {
  const Holiday({required this.date, required this.name, required this.type});

  final DateTime date;
  final String name;
  final String type; // mis. "Libur Nasional", "Cuti Bersama"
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
}
