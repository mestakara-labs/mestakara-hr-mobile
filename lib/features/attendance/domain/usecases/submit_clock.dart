import '../../../../core/domain/result.dart';
import '../../../field_duty/domain/field_duty_entities.dart';
import '../../../locations/domain/location_entities.dart';
import '../../../wellbeing/domain/wellbeing_entities.dart';
import '../attendance_entities.dart';
import '../attendance_queue_repository.dart';

/// Isian absen sendiri saat tombol absen ditekan.
class ClockRequest {
  const ClockRequest({
    required this.userId,
    required this.type,
    required this.fix,
    required this.area,
    required this.integrity,
    required this.online,
    this.shift,
    this.mood,
    this.note,
    this.fieldDuty,
  });

  final String userId;
  final ClockEventType type;
  final GpsFix fix;
  final AreaCheck area;

  /// Hasil pemeriksaan integritas HP dalam bentuk JSON (SEC-06).
  final Map<String, dynamic> integrity;

  /// Status koneksi HP saat tombol ditekan.
  final bool online;
  final ShiftInfo? shift;
  final Mood? mood;
  final MoodNote? note;

  /// Diisi hanya pada mode Dinas Luar.
  final FieldDutyInfo? fieldDuty;
}

/// Menyimpan & mengirim absen sendiri (PRD 7.3 langkah 5–8).
///
/// Urutan:
///  1. Buat UUID dan absen (ATT-06, ATT-07).
///  2. Simpan ke antrean lokal DULU (SYNC-01).
///  3. Jika online, langsung coba kirim.
///  4. Jika gagal terkirim, absen ditandai offline (pakai jam HP) dan tetap
///     menunggu di antrean untuk dikirim otomatis nanti.
class SubmitClock {
  SubmitClock(
    this._queue, {
    required this.syncNow,
    required this.newId,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AttendanceQueueRepository _queue;

  /// Kirim antrean sekarang (lihat SyncQueue).
  final Future<Map<String, SyncResult>> Function() syncNow;

  /// Pembuat UUID absen (ATT-06).
  final String Function() newId;

  final DateTime Function() _now;

  /// [Err] hanya bila absen gagal disimpan di HP.
  Future<Result<ClockOutcome>> call(ClockRequest r) async {
    final id = newId();
    final now = _now();
    final isFieldDuty = r.fieldDuty != null;

    final placeName = r.area.nearest?.name ?? 'Lokasi kerja';
    final locationLabel = isFieldDuty
        ? 'Dinas luar'
        : '$placeName · ${r.area.inside ? 'dalam area' : 'luar area'}';

    final event = ClockEvent(
      id: id,
      userId: r.userId,
      type: r.type,
      deviceTime: now,
      latitude: r.fix.latitude,
      longitude: r.fix.longitude,
      accuracyM: r.fix.accuracyM,
      isOffline: !r.online,
      integrity: r.integrity,
      locationLabel: locationLabel,
      mood: r.mood,
      note: r.note,
      fieldDuty: r.fieldDuty,
    );

    if (await _queue.addClock(event) case Err(:final failure)) return Err(failure);

    SyncResult? result;
    if (r.online) result = (await syncNow())[id];

    // Belum terkirim padahal dibuat "online" → ternyata server tidak terjangkau.
    // Tandai offline agar server memakai jam HP sebagai waktu absen (TIME-03).
    if (result == null && !event.isOffline) {
      if (await _queue.replaceClock(event.asOffline()) case Err(:final failure)) {
        return Err(failure);
      }
    }

    final status = result == null
        ? SendStatus.waiting
        : (result.accepted ? SendStatus.sent : SendStatus.rejected);

    return Ok(
      ClockOutcome(
        isClockIn: r.type.isClockIn,
        time: result?.occurredAt ?? now,
        status: status,
        isOffline: result == null || !r.online,
        locationLabel: status == SendStatus.waiting ? '$placeName · pratinjau' : locationLabel,
        shiftLabel: r.shift?.label,
        attendanceLabel: result?.attendanceLabel,
        rejectReason: result?.message,
        mood: r.mood,
        noteCount: r.note?.hasNote == true ? 1 : 0,
        isFieldDuty: isFieldDuty,
        checkoutWindow: r.shift?.window(false),
      ),
    );
  }
}
