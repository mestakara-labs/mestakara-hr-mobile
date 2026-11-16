import '../../../core/connectivity.dart';
import '../../../core/formatters.dart';
import '../../../core/platform/device_identity.dart';
import '../../../core/token_storage.dart';
import '../../attendance/attendance_queue.dart';
import '../../attendance/sync_service.dart';
import '../domain/proxy_attendance_entities.dart';
import 'proxy_attendance_mapper.dart';

/// Antrean absen di HP untuk absen oleh atasan (sumber data lokal).
///
/// Absen bawahan memakai antrean & SyncService milik fitur absen (kind
/// 'proxy'), agar tetap tersimpan saat offline dan dikirim ulang otomatis
/// (PRD 6 Keandalan). File ini hanya memanggilnya, tidak mengubahnya.
class ProxyAttendanceQueueDataSource {
  const ProxyAttendanceQueueDataSource();

  /// Absen bawahan di antrean HP (menunggu sinyal / ditolak) pada [date],
  /// milik pengguna yang login.
  Future<List<RecordedEvent>> recorded(DateTime date) async {
    final userId = await TokenStorage.readUserId();
    final queued = userId == null ? <QueuedEvent>[] : await AttendanceQueue.all(userId);
    return queued
        .where((q) => q.kind == 'proxy' && Fmt.apiDate(q.deviceTime) == Fmt.apiDate(date))
        .map(recordedEventFromQueue)
        .toList();
  }

  /// Simpan satu absen per bawahan ke antrean (kind 'proxy'), lalu langsung
  /// coba kirim lewat SyncService.
  Future<Map<String, ProxySendResult>> enqueueAndSync(List<ProxyEntry> entries) async {
    final deviceId = await DeviceIdentity.deviceId();
    final online = await checkOnline();

    for (final e in entries) {
      final typeLabel = e.eventType.isClockIn ? 'Masuk' : 'Pulang';
      await AttendanceQueue.add(QueuedEvent(
        id: e.id,
        userId: e.recordedById,
        kind: 'proxy',
        eventType: eventTypeToApi(e.eventType),
        deviceTime: e.time,
        title: e.subordinate.name,
        subtitle: '$typeLabel · oleh atasan',
        payload: proxyEntryToPayload(e, deviceId: deviceId, isOffline: !online),
      ));
    }

    final results = await SyncService.syncNow();
    return {
      for (final e in entries)
        if (results[e.id] case final r?)
          e.id: ProxySendResult(accepted: r.accepted, message: r.message),
    };
  }
}
