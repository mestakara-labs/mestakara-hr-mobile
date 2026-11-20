/// Entity beranda. Dart murni: tanpa JSON, tanpa UI.
library;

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
}

/// Absen masuk/pulang yang sudah tercatat di server.
class TodayClock {
  const TodayClock({required this.time, required this.label});
  final DateTime time;
  final String label; // "Tepat waktu"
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
}

/// Satu hari di "Jadwal Minggu Ini".
class WeekDay {
  const WeekDay({
    required this.date,
    required this.shiftName,
    required this.isOff,
    this.shiftCode,
    this.startTime,
    this.endTime,
    this.holidayName,
  });
  final DateTime date;
  final String shiftName; // "Demo Mobile Pagi", "Tanpa jadwal"
  final bool isOff;
  final String? shiftCode; // "DM" (singkat, untuk chip)
  final String? startTime; // "07:00"
  final String? endTime;
  final String? holidayName;
}

/// Ringkasan bawahan untuk beranda atasan (sudah/belum diabsen hari ini).
class SubordinateCounts {
  const SubordinateCounts({required this.total, required this.notClockedIn});
  final int total;
  final int notClockedIn;
  int get clockedIn => total - notClockedIn;
}
