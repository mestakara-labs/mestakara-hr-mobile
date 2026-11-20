import 'dart:convert';

import '../../../core/formatters.dart';
import '../../../shared/data/field_duty_mapper.dart';
import '../../../shared/data/wellbeing_mapper.dart';
import '../domain/attendance_entities.dart';

/// JSON API & baris SQLite ↔ entity absen.
/// Satu-satunya tempat nama kolom API dan kolom tabel antrean dikenal.

// ------------------------------------------------------------- shift & riwayat

ShiftInfo shiftInfoFromJson(Map<String, dynamic> j) => ShiftInfo(
  name: j['shift_name'] ?? '-',
  start: j['start_time'] ?? '',
  end: j['end_time'] ?? '',
  checkinOpen: j['checkin_open'] ?? '',
  checkinClose: j['checkin_close'] ?? '',
  checkoutOpen: j['checkout_open'] ?? '',
  checkoutClose: j['checkout_close'] ?? '',
  onTimeUntil: j['on_time_until'] ?? '',
);

HistorySummary historySummaryFromJson(Map<String, dynamic> j) => HistorySummary(
  attendanceRate: (j['attendance_rate'] as num? ?? 0).toDouble(),
  workedDays: j['worked_days'] ?? 0,
  activeDays: j['active_days'] ?? 0,
  counts: (j['counts'] as Map? ?? {}).map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
  outsideArea: j['outside_area'] ?? 0,
  offline: j['offline'] ?? 0,
  bySupervisor: j['by_supervisor'] ?? 0,
);

HistoryDay historyDayFromJson(Map<String, dynamic> j) {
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

HistoryMonth historyMonthFromJson(Map<String, dynamic> j) => HistoryMonth(
  summary: historySummaryFromJson(j['summary'] ?? {}),
  days: (j['days'] as List? ?? []).map((e) => historyDayFromJson(e)).toList(),
);

HistoryEvent historyEventFromJson(Map<String, dynamic> j) {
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

HistoryDetail historyDetailFromJson(Map<String, dynamic> j) => HistoryDetail(
  day: historyDayFromJson(j),
  shiftLabel: j['shift_label'] ?? '-',
  workMinutes: j['work_minutes'] ?? 0,
  earlyLeaveMinutes: j['early_leave_minutes'] ?? 0,
  recordedBy: j['recorded_by'] ?? '-',
  events: (j['events'] as List? ?? []).map((e) => historyEventFromJson(e)).toList(),
);

// ------------------------------------------------------------- pengiriman

/// Satu jawaban di `data[]` POST /mobile/attendance-events (dan
/// /mobile/subordinate-attendance-events).
SyncResult syncResultFromJson(Map<String, dynamic> j) {
  final accepted = j['status'] == 'accepted';
  return SyncResult(
    id: j['id'].toString(),
    accepted: accepted,
    message: accepted ? null : (j['message'] ?? 'Ditolak server').toString(),
    occurredAt: parseDate(j['occurred_at']),
    attendanceLabel: j['attendance_label']?.toString(),
  );
}

/// 'clock_in' | 'clock_out'
String clockEventTypeToApi(ClockEventType t) => t.isClockIn ? 'clock_in' : 'clock_out';

/// Isi `events[]` POST /mobile/attendance-events, disimpan apa adanya di
/// antrean HP. Kuncinya sama persis dengan versi sebelum refactor agar
/// server & antrean lama tetap cocok.
///
/// Isi curhat (`note`) pribadi: payload ini jangan dicatat ke log (PRD 6).
Map<String, dynamic> clockEventToPayload(ClockEvent e, {required String deviceId}) => {
  'id': e.id,
  'event_type': clockEventTypeToApi(e.type),
  'device_time': Fmt.apiDateTime(e.deviceTime),
  'latitude': e.latitude,
  'longitude': e.longitude,
  'accuracy_m': e.accuracyM,
  'device_id': deviceId,
  'is_offline': e.isOffline,
  'integrity': e.integrity,
  'mood': e.mood?.api,
  'note': e.note == null ? null : moodNoteToJson(e.note!),
  'attendance_mode': e.isFieldDuty ? 'field_duty' : 'regular',
  'field_duty': e.fieldDuty == null ? null : fieldDutyToJson(e.fieldDuty!),
};

/// Absen sendiri → baris antrean (kind 'self').
QueuedEvent clockEventToQueued(ClockEvent e, {required String deviceId}) => QueuedEvent(
  id: e.id,
  userId: e.userId,
  kind: queueKindSelf,
  eventType: clockEventTypeToApi(e.type),
  deviceTime: e.deviceTime,
  title: '${e.type.isClockIn ? 'Absen Masuk' : 'Absen Pulang'} · ${Fmt.shortDayDate(e.deviceTime)}',
  subtitle: '${e.locationLabel} (pratinjau)',
  payload: clockEventToPayload(e, deviceId: deviceId),
);

// ------------------------------------------------------------- tabel antrean

/// Baris tabel `attendance_queue`. Format kolom & JSON payload JANGAN diubah:
/// antrean lama di HP pengguna harus tetap terbaca dan terkirim.
Map<String, Object?> queuedEventToRow(QueuedEvent e) => {
  'id': e.id,
  'user_id': e.userId,
  'kind': e.kind,
  'event_type': e.eventType,
  'device_time': e.deviceTime.toIso8601String(),
  'title': e.title,
  'subtitle': e.subtitle,
  'payload': jsonEncode(e.payload),
  'status': e.status.name,
  'reject_reason': e.rejectReason,
  'last_attempt_at': e.lastAttemptAt?.toIso8601String(),
  'created_at': e.createdAt.toIso8601String(),
};

QueuedEvent queuedEventFromRow(Map<String, Object?> r) => QueuedEvent(
  id: r['id'] as String,
  userId: r['user_id'] as String,
  kind: r['kind'] as String,
  eventType: r['event_type'] as String,
  deviceTime: DateTime.parse(r['device_time'] as String),
  title: r['title'] as String,
  subtitle: r['subtitle'] as String,
  payload: jsonDecode(r['payload'] as String) as Map<String, dynamic>,
  status: QueueStatus.values.byName(r['status'] as String),
  rejectReason: r['reject_reason'] as String?,
  lastAttemptAt: r['last_attempt_at'] == null
      ? null
      : DateTime.parse(r['last_attempt_at'] as String),
  createdAt: DateTime.parse(r['created_at'] as String),
);
