import '../../../core/connectivity.dart';
import '../../../core/domain/result.dart';
import '../../../core/formatters.dart';
import '../../../core/platform/device_identity.dart';
import '../../../core/token_storage.dart';
import '../../attendance/domain/attendance_entities.dart';
import '../../attendance/domain/attendance_queue_repository.dart';
import '../domain/proxy_attendance_entities.dart';
import 'proxy_attendance_mapper.dart';

/// Antrean absen di HP untuk absen oleh atasan (sumber data lokal).
///
/// Absen bawahan memakai antrean & pengirim antrean milik fitur absen (kind
/// 'proxy'), agar tetap tersimpan saat offline dan dikirim ulang otomatis
/// (PRD 6 Keandalan). File ini hanya memanggilnya lewat kontrak domain
/// absensi (dirangkai di lib/app/providers.dart), tidak mengubahnya.
class ProxyAttendanceQueueDataSource {
  const ProxyAttendanceQueueDataSource(this._queue, this._syncNow);

  final AttendanceQueueRepository _queue;

  /// Kirim antrean sekarang; hasil per id absen (lihat SyncQueue absensi).
  final Future<Map<String, SyncResult>> Function() _syncNow;

  /// Absen bawahan di antrean HP (menunggu sinyal / ditolak) pada [date],
  /// milik pengguna yang login.
  Future<List<RecordedEvent>> recorded(DateTime date) async {
    final userId = await TokenStorage.readUserId();
    final queued = userId == null ? <QueuedEvent>[] : (await _queue.all(userId)).valueOrThrow;
    return queued
        .where((q) => q.kind == queueKindProxy && Fmt.apiDate(q.deviceTime) == Fmt.apiDate(date))
        .map(recordedEventFromQueue)
        .toList();
  }

  /// Simpan satu absen per bawahan ke antrean (kind 'proxy'), lalu langsung
  /// coba kirim lewat pengirim antrean.
  Future<Map<String, ProxySendResult>> enqueueAndSync(List<ProxyEntry> entries) async {
    final deviceId = await DeviceIdentity.deviceId();
    final online = await checkOnline();

    for (final e in entries) {
      final typeLabel = e.eventType.isClockIn ? 'Masuk' : 'Pulang';
      final saved = await _queue.add(QueuedEvent(
        id: e.id,
        userId: e.recordedById,
        kind: queueKindProxy,
        eventType: eventTypeToApi(e.eventType),
        deviceTime: e.time,
        title: e.subordinate.name,
        subtitle: '$typeLabel · oleh atasan',
        payload: proxyEntryToPayload(e, deviceId: deviceId, isOffline: !online),
      ));
      if (saved case Err(:final failure)) throw failure;
    }

    final results = await _syncNow();
    return {
      for (final e in entries)
        if (results[e.id] case final r?)
          e.id: ProxySendResult(accepted: r.accepted, message: r.message),
    };
  }
}
