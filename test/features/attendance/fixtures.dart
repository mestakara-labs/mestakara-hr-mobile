import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/locations/domain/location_entities.dart';

/// Data contoh bersama untuk tes fitur absen.

/// Titik GPS [fixA] berada ±25 m dari Blok A (di dalam radius).
const blokA = WorkLocation(id: '1', name: 'Kebun Blok A', latitude: -6.7712, longitude: 107.6105, radiusM: 100);

const fixA = GpsFix(latitude: -6.77125, longitude: 107.61072, accuracyM: 7.5, isMocked: false);

const shiftPagi = ShiftInfo(
  name: 'Pagi',
  start: '08:00',
  end: '16:00',
  checkinOpen: '07:30',
  checkinClose: '08:10',
  checkoutOpen: '16:00',
  checkoutClose: '20:00',
);

const integrityJson = {
  'rooted': false,
  'emulator': false,
  'mocked_location': false,
  'developer_mode': false,
};

QueuedEvent queued(
  String id, {
  String kind = queueKindSelf,
  String eventType = 'clock_in',
  QueueStatus status = QueueStatus.pending,
  DateTime? deviceTime,
  bool isOffline = false,
  String userId = 'u1',
  String? rejectReason,
}) => QueuedEvent(
  id: id,
  userId: userId,
  kind: kind,
  eventType: eventType,
  deviceTime: deviceTime ?? DateTime(2026, 11, 16, 7, 45),
  title: 'Absen Masuk · Sen, 16 Nov',
  subtitle: 'Kebun Blok A · dalam area (pratinjau)',
  payload: {'id': id, 'is_offline': isOffline},
  status: status,
  rejectReason: rejectReason,
  createdAt: DateTime(2026, 11, 16, 7, 45),
);
