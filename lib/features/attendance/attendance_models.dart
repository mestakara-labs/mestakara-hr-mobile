import '../../core/formatters.dart';

/// Shift hari ini (bagian `shift` dari GET /mobile/today).
class ShiftInfo {
  const ShiftInfo({
    required this.name,
    required this.start,
    required this.end,
    required this.checkinOpen,
    required this.checkinClose,
    required this.checkoutOpen,
    required this.checkoutClose,
  });

  final String name; // "Pagi"
  final String start; // "08:00"
  final String end;
  final String checkinOpen;
  final String checkinClose;
  final String checkoutOpen;
  final String checkoutClose;

  /// "Pagi · 08.00–16.00"
  String get label => '$name · ${_dot(start)}–${_dot(end)}';

  /// "07.30 – 08.10" (masuk) atau "16.00 – 20.00" (pulang)
  String window(bool clockIn) => clockIn
      ? '${_dot(checkinOpen)} – ${_dot(checkinClose)}'
      : '${_dot(checkoutOpen)} – ${_dot(checkoutClose)}';

  static String _dot(String hhmm) => hhmm.replaceAll(':', '.');

  factory ShiftInfo.fromJson(Map<String, dynamic> j) => ShiftInfo(
    name: j['shift_name'] ?? '-',
    start: j['start_time'] ?? '',
    end: j['end_time'] ?? '',
    checkinOpen: j['checkin_open'] ?? '',
    checkinClose: j['checkin_close'] ?? '',
    checkoutOpen: j['checkout_open'] ?? '',
    checkoutClose: j['checkout_close'] ?? '',
  );
}

// ------------------------------------------------------------- riwayat

/// Ringkasan bulan (GET /mobile/attendance-history → summary).
class HistorySummary {
  const HistorySummary({
    required this.attendanceRate,
    required this.workedDays,
    required this.activeDays,
    required this.counts,
    required this.outsideArea,
    required this.offline,
    required this.bySupervisor,
  });

  final double attendanceRate; // 95.5
  final int workedDays;
  final int activeDays;
  final Map<String, int> counts; // K, I, S, C, M, L
  final int outsideArea;
  final int offline;
  final int bySupervisor;

  factory HistorySummary.fromJson(Map<String, dynamic> j) => HistorySummary(
    attendanceRate: (j['attendance_rate'] as num? ?? 0).toDouble(),
    workedDays: j['worked_days'] ?? 0,
    activeDays: j['active_days'] ?? 0,
    counts: (j['counts'] as Map? ?? {}).map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
    outsideArea: j['outside_area'] ?? 0,
    offline: j['offline'] ?? 0,
    bySupervisor: j['by_supervisor'] ?? 0,
  );
}

/// Status kirim satu hari di riwayat (HIST-02).
enum SyncState { sent, waiting, rejected, none }

/// Satu baris hari di riwayat.
class HistoryDay {
  const HistoryDay({
    required this.date,
    required this.code,
    required this.codeLabel,
    required this.flags,
    this.clockIn,
    this.clockOut,
    this.lateMinutes = 0,
    this.note,
    this.sync = SyncState.sent,
  });

  final DateTime date;
  final String code; // K, I, S, C, M, L
  final String codeLabel; // Kerja, Sakit, ...
  final List<String> flags; // outside_area, offline, by_supervisor, field_duty
  final DateTime? clockIn;
  final DateTime? clockOut;
  final int lateMinutes;
  final String? note;
  final SyncState sync;

  bool get isOff => code == 'L';
  bool get hasClock => clockIn != null || clockOut != null;

  HistoryDay copyWith({SyncState? sync, DateTime? clockIn, DateTime? clockOut, List<String>? flags}) =>
      HistoryDay(
        date: date,
        code: code,
        codeLabel: codeLabel,
        flags: flags ?? this.flags,
        clockIn: clockIn ?? this.clockIn,
        clockOut: clockOut ?? this.clockOut,
        lateMinutes: lateMinutes,
        note: note,
        sync: sync ?? this.sync,
      );

  factory HistoryDay.fromJson(Map<String, dynamic> j) {
    final hasClock = j['clock_in'] != null || j['clock_out'] != null;
    return HistoryDay(
      date: DateTime.parse(j['date']),
      code: j['code'] ?? '-',
      codeLabel: j['code_label'] ?? '',
      flags: (j['flags'] as List? ?? []).cast<String>(),
      clockIn: parseDate(j['clock_in']),
      clockOut: parseDate(j['clock_out']),
      lateMinutes: j['late_minutes'] ?? 0,
      note: j['note'],
      sync: hasClock ? SyncState.sent : SyncState.none,
    );
  }
}

class HistoryMonth {
  const HistoryMonth({required this.summary, required this.days});

  final HistorySummary summary;
  final List<HistoryDay> days;

  factory HistoryMonth.fromJson(Map<String, dynamic> j) => HistoryMonth(
    summary: HistorySummary.fromJson(j['summary'] ?? {}),
    days: (j['days'] as List? ?? []).map((e) => HistoryDay.fromJson(e)).toList(),
  );
}

/// Satu rekam absen di detail riwayat.
class HistoryEvent {
  const HistoryEvent({
    required this.eventType,
    required this.occurredAt,
    required this.isOffline,
    required this.isValid,
    required this.locationName,
    required this.bySupervisor,
    this.receivedAt,
    this.distanceM,
    this.accuracyM,
    this.latitude,
    this.longitude,
    this.areaLatitude,
    this.areaLongitude,
    this.areaRadiusM,
  });

  final String eventType;
  final DateTime occurredAt;
  final DateTime? receivedAt;
  final bool isOffline;
  final bool isValid;
  final bool bySupervisor;
  final String locationName;
  final num? distanceM;
  final num? accuracyM;
  final double? latitude;
  final double? longitude;
  final double? areaLatitude;
  final double? areaLongitude;
  final double? areaRadiusM;

  bool get isClockIn => eventType == 'clock_in';

  factory HistoryEvent.fromJson(Map<String, dynamic> j) {
    final area = j['work_location'] as Map<String, dynamic>?;
    return HistoryEvent(
      eventType: j['event_type'],
      occurredAt: parseDate(j['occurred_at'])!,
      receivedAt: parseDate(j['received_at']),
      isOffline: j['is_offline'] == true,
      isValid: j['is_valid'] != false,
      bySupervisor: j['by_supervisor'] == true,
      locationName: j['location_name'] ?? '-',
      distanceM: j['distance_m'],
      accuracyM: j['accuracy_m'],
      latitude: (j['latitude'] as num?)?.toDouble(),
      longitude: (j['longitude'] as num?)?.toDouble(),
      areaLatitude: (area?['latitude'] as num?)?.toDouble(),
      areaLongitude: (area?['longitude'] as num?)?.toDouble(),
      areaRadiusM: (area?['radius_m'] as num?)?.toDouble(),
    );
  }
}

/// Detail satu hari (GET /mobile/attendance-history/{date}).
class HistoryDetail {
  const HistoryDetail({
    required this.day,
    required this.shiftLabel,
    required this.workMinutes,
    required this.earlyLeaveMinutes,
    required this.recordedBy,
    required this.events,
  });

  final HistoryDay day;
  final String shiftLabel;
  final int workMinutes;
  final int earlyLeaveMinutes;
  final String recordedBy;
  final List<HistoryEvent> events;

  factory HistoryDetail.fromJson(Map<String, dynamic> j) => HistoryDetail(
    day: HistoryDay.fromJson(j),
    shiftLabel: j['shift_label'] ?? '-',
    workMinutes: j['work_minutes'] ?? 0,
    earlyLeaveMinutes: j['early_leave_minutes'] ?? 0,
    recordedBy: j['recorded_by'] ?? '-',
    events: (j['events'] as List? ?? []).map((e) => HistoryEvent.fromJson(e)).toList(),
  );
}
