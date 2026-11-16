import 'package:uuid/uuid.dart';

import '../../core/formatters.dart';
import '../../core/platform/device_identity.dart';
import '../../core/platform/device_integrity.dart';
import '../auth/domain/auth_entities.dart';
import '../locations/domain/location_entities.dart';
import '../wellbeing/domain/wellbeing_entities.dart';
import 'attendance_models.dart';
import 'attendance_queue.dart';
import 'screens/clock_result_screen.dart';
import 'sync_service.dart';

/// Menyimpan & mengirim absen sendiri (PRD 7.3 langkah 5–8).
///
/// Urutan:
///  1. Buat UUID dan payload absen (ATT-06, ATT-07).
///  2. Simpan ke antrean lokal DULU (SYNC-01).
///  3. Jika online, langsung coba kirim.
///  4. Jika gagal terkirim, absen ditandai offline (pakai jam HP) dan tetap
///     menunggu di antrean untuk dikirim otomatis nanti.
Future<ClockOutcome> submitClock({
  required AppUser user,
  required String eventType, // 'clock_in' | 'clock_out'
  required GpsFix fix,
  required AreaCheck area,
  required IntegrityResult integrity,
  required bool online,
  required ShiftInfo? shift,
  Mood? mood,
  Map<String, dynamic>? note,
  Map<String, dynamic>? fieldDuty, // diisi hanya pada mode Dinas Luar
}) async {
  final id = const Uuid().v4();
  final now = DateTime.now();
  final isClockIn = eventType == 'clock_in';
  final isFieldDuty = fieldDuty != null;

  final payload = <String, dynamic>{
    'id': id,
    'event_type': eventType,
    'device_time': now.toIso8601String(),
    'latitude': fix.latitude,
    'longitude': fix.longitude,
    'accuracy_m': fix.accuracyM,
    'device_id': await DeviceIdentity.deviceId(),
    'is_offline': !online,
    'integrity': integrity.toJson(),
    'mood': mood?.api,
    'note': note,
    'attendance_mode': isFieldDuty ? 'field_duty' : 'regular',
    'field_duty': fieldDuty,
  };

  final placeName = area.nearest?.name ?? 'Lokasi kerja';
  final locationLabel = isFieldDuty
      ? 'Dinas luar'
      : '$placeName · ${area.inside ? 'dalam area' : 'luar area'}';

  QueuedEvent makeEvent(Map<String, dynamic> p) => QueuedEvent(
    id: id,
    userId: user.id,
    kind: 'self',
    eventType: eventType,
    deviceTime: now,
    title: '${isClockIn ? 'Absen Masuk' : 'Absen Pulang'} · ${Fmt.shortDayDate(now)}',
    subtitle: '$locationLabel (pratinjau)',
    payload: p,
  );

  await AttendanceQueue.add(makeEvent(payload));

  SyncResult? result;
  if (online) result = (await SyncService.syncNow())[id];

  // Belum terkirim padahal dibuat "online" → ternyata server tidak terjangkau.
  // Tandai offline agar server memakai jam HP sebagai waktu absen (TIME-03).
  if (result == null && payload['is_offline'] == false) {
    await AttendanceQueue.remove(id);
    await AttendanceQueue.add(makeEvent({...payload, 'is_offline': true}));
  }

  final status = result == null
      ? SendStatus.waiting
      : (result.accepted ? SendStatus.sent : SendStatus.rejected);
  final serverTime = parseDate(result?.data['occurred_at']);

  return ClockOutcome(
    isClockIn: isClockIn,
    time: serverTime ?? now,
    status: status,
    isOffline: result == null || !online,
    locationLabel: status == SendStatus.waiting ? '$placeName · pratinjau' : locationLabel,
    shiftLabel: shift?.label,
    attendanceLabel: result?.data['attendance_label']?.toString(),
    rejectReason: result?.message,
    mood: mood,
    noteCount: note == null ? 0 : 1,
    isFieldDuty: isFieldDuty,
    checkoutWindow: shift?.window(false),
  );
}
