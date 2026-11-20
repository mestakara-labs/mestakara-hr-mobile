/// Entity absen sendiri: shift hari ini, riwayat, antrean HP, dan hasil
/// absen (lapisan domain, Dart murni).
///
/// Parsing JSON & baris SQLite ada di data/attendance_mapper.dart.
library;

import '../../field_duty/domain/field_duty_entities.dart';
import '../../wellbeing/domain/wellbeing_entities.dart';

// ------------------------------------------------------------- shift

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
    this.onTimeUntil = '',
  });

  final String name; // "Pagi"
  final String start; // "08:00"
  final String end;
  final String checkinOpen;
  /// Akhir jendela absen masuk = selesai shift. Lewat [onTimeUntil] tetap
  /// diterima tetapi dihitung terlambat.
  final String checkinClose;
  final String checkoutOpen;
  final String checkoutClose;

  /// Batas tepat waktu (mulai + toleransi), mis. "08:10". Kosong bila
  /// server tidak mengirim.
  final String onTimeUntil;

  /// "08.10", atau null bila tidak diketahui.
  String? get onTimeLabel => onTimeUntil.isEmpty ? null : _dot(onTimeUntil);

  /// "Pagi · 08.00–16.00"
  String get label => '$name · ${_dot(start)}–${_dot(end)}';

  /// "07.30 – 08.10" (masuk) atau "16.00 – 20.00" (pulang)
  String window(bool clockIn) => clockIn
      ? '${_dot(checkinOpen)} – ${_dot(checkinClose)}'
      : '${_dot(checkoutOpen)} – ${_dot(checkoutClose)}';

  static String _dot(String hhmm) => hhmm.replaceAll(':', '.');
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
}

class HistoryMonth {
  const HistoryMonth({required this.summary, required this.days});

  final HistorySummary summary;
  final List<HistoryDay> days;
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
}

// ------------------------------------------------------------- antrean HP

/// Jenis absen di antrean: absen sendiri atau absen bawahan oleh atasan.
/// Nilainya tersimpan apa adanya di kolom `kind` (jangan diubah, agar
/// antrean lama di HP pengguna tetap terbaca).
const queueKindSelf = 'self';
const queueKindProxy = 'proxy';

/// Status absen di antrean HP (SYNC-09).
enum QueueStatus { pending, sending, rejected }

/// Satu absen di antrean lokal.
class QueuedEvent {
  QueuedEvent({
    required this.id,
    required this.userId,
    required this.kind,
    required this.eventType,
    required this.deviceTime,
    required this.title,
    required this.subtitle,
    required this.payload,
    this.status = QueueStatus.pending,
    this.rejectReason,
    this.lastAttemptAt,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id; // UUID dari HP (ATT-06)
  final String userId;
  final String kind; // 'self' | 'proxy'
  final String eventType; // 'clock_in' | 'clock_out'
  final DateTime deviceTime;
  final String title; // mis. "Absen Masuk"
  final String subtitle; // mis. "Blok A · dalam area (pratinjau)"
  final Map<String, dynamic> payload; // dikirim apa adanya ke server
  final QueueStatus status;
  final String? rejectReason;
  final DateTime? lastAttemptAt;
  final DateTime createdAt;

  bool get isOffline => payload['is_offline'] == true;
  bool get isClockIn => eventType == 'clock_in';
}

/// Absen yang belum terkirim (menunggu/mengirim). Yang ditolak server
/// tidak dihitung: tidak akan dikirim ulang (SYNC-05).
List<QueuedEvent> unsentOf(Iterable<QueuedEvent> items) =>
    items.where((e) => e.status != QueueStatus.rejected).toList();

/// Jawaban server untuk satu absen yang dikirim dari antrean.
class SyncResult {
  const SyncResult({
    required this.id,
    required this.accepted,
    this.message,
    this.occurredAt,
    this.attendanceLabel,
  });

  /// Id absen (UUID dari HP).
  final String id;

  /// true = diterima server. false = ditolak server.
  final bool accepted;

  /// Alasan penolakan dari server (null bila diterima).
  final String? message;

  /// Waktu absen menurut server (waktu server bila online, jam HP bila offline).
  final DateTime? occurredAt;

  /// Keterangan kehadiran dari server, mis. "Tepat waktu".
  final String? attendanceLabel;
}

// ------------------------------------------------------------- absen sendiri

/// Jenis absen sendiri.
enum ClockEventType {
  clockIn,
  clockOut;

  bool get isClockIn => this == clockIn;
}

/// Satu absen sendiri yang akan disimpan ke antrean lalu dikirim
/// (ATT-06, ATT-07). Diubah menjadi payload API oleh data/attendance_mapper.dart.
class ClockEvent {
  const ClockEvent({
    required this.id,
    required this.userId,
    required this.type,
    required this.deviceTime,
    required this.latitude,
    required this.longitude,
    required this.accuracyM,
    required this.isOffline,
    required this.integrity,
    required this.locationLabel,
    this.mood,
    this.note,
    this.fieldDuty,
  });

  final String id; // UUID dari HP (ATT-06)
  final String userId;
  final ClockEventType type;
  final DateTime deviceTime;
  final double latitude;
  final double longitude;
  final double accuracyM;

  /// true = server memakai jam HP sebagai waktu absen (TIME-03).
  final bool isOffline;

  /// Hasil pemeriksaan integritas HP (SEC-06), sudah dalam bentuk JSON.
  final Map<String, dynamic> integrity;

  /// "Kebun Blok A · dalam area" atau "Dinas luar" — teks antrean.
  final String locationLabel;

  final Mood? mood;

  /// Curhat (MOOD-02). Isinya pribadi: jangan dicatat ke log (PRD 6).
  final MoodNote? note;

  /// Keterangan dinas luar; diisi hanya pada mode Dinas Luar (DL-03).
  final FieldDutyInfo? fieldDuty;

  bool get isFieldDuty => fieldDuty != null;

  /// Salinan yang ditandai offline (pakai jam HP).
  ClockEvent asOffline() => ClockEvent(
    id: id,
    userId: userId,
    type: type,
    deviceTime: deviceTime,
    latitude: latitude,
    longitude: longitude,
    accuracyM: accuracyM,
    isOffline: true,
    integrity: integrity,
    locationLabel: locationLabel,
    mood: mood,
    note: note,
    fieldDuty: fieldDuty,
  );
}

/// Status pengiriman absen setelah tombol absen ditekan.
enum SendStatus {
  /// Diterima server.
  sent,

  /// Tersimpan di HP, menunggu sinyal.
  waiting,

  /// Ditolak server (mis. sudah absen, periode dikunci).
  rejected,
}

/// Data yang ditampilkan layar hasil absen (ATT-08, MOOD-06).
class ClockOutcome {
  const ClockOutcome({
    required this.isClockIn,
    required this.time,
    required this.status,
    required this.isOffline,
    required this.locationLabel,
    this.shiftLabel,
    this.attendanceLabel,
    this.rejectReason,
    this.mood,
    this.noteCount = 0,
    this.isFieldDuty = false,
    this.checkoutWindow,
  });

  final bool isClockIn;
  final DateTime time;
  final SendStatus status;
  final bool isOffline;
  final String locationLabel; // "Kebun Blok A · dalam area"
  final String? shiftLabel; // "Pagi · 08.00–16.00"
  final String? attendanceLabel; // dari server: "Tepat waktu"
  final String? rejectReason;
  final Mood? mood;
  final int noteCount;
  final bool isFieldDuty;
  final String? checkoutWindow; // "16.00 – 20.00", untuk info setelah absen masuk
}
