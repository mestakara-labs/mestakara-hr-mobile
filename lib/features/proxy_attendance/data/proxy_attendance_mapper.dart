import '../../../core/formatters.dart';
import '../../attendance/domain/attendance_entities.dart';
import '../domain/proxy_attendance_entities.dart';

/// JSON API & baris antrean HP → entity absen oleh atasan.
/// Satu-satunya tempat nama kolom API dikenal.

/// 'clock_in' | 'clock_out'
String eventTypeToApi(ProxyEventType t) => t.isClockIn ? 'clock_in' : 'clock_out';

ProxyEventType eventTypeFromApi(String? v) =>
    v == 'clock_out' ? ProxyEventType.clockOut : ProxyEventType.clockIn;

/// Nilai parameter `filter` di GET /mobile/subordinates.
String subordinateFilterToApi(SubordinateFilter f) => switch (f) {
  SubordinateFilter.notClockedIn => 'not_clocked_in',
  SubordinateFilter.notClockedOut => 'not_clocked_out',
  SubordinateFilter.all => 'all',
};

SubordinateClock? subordinateClockFromJson(Map<String, dynamic>? j) => j == null
    ? null
    : SubordinateClock(time: parseDate(j['time'])!, byName: j['by_name'] ?? '-');

Subordinate subordinateFromJson(Map<String, dynamic> j) => Subordinate(
  id: j['id'].toString(),
  name: j['name'] ?? '',
  nik: j['nik'] ?? '',
  positionName: j['position_name'] ?? '',
  groupName: j['group_name'] ?? '',
  clockIn: subordinateClockFromJson(j['clock_in']),
  clockOut: subordinateClockFromJson(j['clock_out']),
);

SubordinatePage subordinatePageFromJson(Map<String, dynamic> j) {
  final meta = j['meta'] as Map<String, dynamic>? ?? {};
  final raw = meta['counts'] as Map? ?? {};
  return SubordinatePage(
    items: (j['data'] as List).map((e) => subordinateFromJson(e)).toList(),
    currentPage: (meta['current_page'] as num?)?.toInt() ?? 1,
    lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
    counts: {
      for (final f in SubordinateFilter.values)
        if (raw[subordinateFilterToApi(f)] != null)
          f: (raw[subordinateFilterToApi(f)] as num).toInt(),
    },
  );
}

/// Absen yang sudah diterima server (GET /mobile/subordinate-attendance-events).
RecordedEvent recordedEventFromJson(Map<String, dynamic> j) => RecordedEvent(
  id: j['id'].toString(),
  employeeName: j['employee_name'] ?? '',
  eventType: eventTypeFromApi(j['event_type'] ?? 'clock_in'),
  time: parseDate(j['time'])!,
  isOffline: j['is_offline'] == true,
  status: RecordedStatus.accepted,
);

/// Absen yang masih di antrean HP (menunggu sinyal / ditolak).
RecordedEvent recordedEventFromQueue(QueuedEvent q) => RecordedEvent(
  id: q.id,
  employeeName: q.title,
  eventType: eventTypeFromApi(q.eventType),
  time: q.deviceTime,
  isOffline: q.isOffline,
  status: q.status == QueueStatus.rejected ? RecordedStatus.rejected : RecordedStatus.pending,
  message: q.rejectReason,
);

/// Isi `events[]` POST /mobile/subordinate-attendance-events, disimpan apa
/// adanya di antrean HP.
Map<String, dynamic> proxyEntryToPayload(
  ProxyEntry e, {
  required String deviceId,
  required bool isOffline,
}) => {
  'id': e.id,
  'employee_id': e.subordinate.id,
  'employee_name': e.subordinate.name, // untuk tampilan di layar Absen Tertunda
  'event_type': eventTypeToApi(e.eventType),
  'device_time': e.time.toUtc().toIso8601String(),
  'latitude': e.latitude,
  'longitude': e.longitude,
  'accuracy_m': e.accuracyM,
  'device_id': deviceId,
  'is_offline': isOffline,
  'integrity': e.integrity,
};
