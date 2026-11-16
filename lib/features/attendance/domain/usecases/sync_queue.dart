import '../../../../core/domain/result.dart';
import '../attendance_entities.dart';
import '../attendance_queue_repository.dart';
import '../attendance_repository.dart';

/// Mengirim antrean absen ke server (PRD 4.7).
///
/// Dipicu dari:
///  - setelah absen dibuat (langsung dicoba kirim, lihat SubmitClock),
///  - koneksi kembali & aplikasi dibuka lagi & tiap 15 menit (lib/app/app.dart),
///  - workmanager tiap 15 menit di latar belakang (presentation/background_sync.dart),
///  - tombol "Kirim Sekarang" di layar Absen Tertunda,
///  - absen bawahan oleh atasan (fitur proxy_attendance).
///
/// Aturan:
///  - Hanya akun pembuat yang mengirim antreannya, dan hanya bila masih ada
///    sesi (SYNC-08).
///  - Absen yang ditolak tidak dikirim ulang.
///  - Diterima server → baru dihapus dari antrean.
///  - Ditolak server → tetap di antrean berstatus "ditolak" beserta alasannya.
///  - Tidak ada sinyal / server error → kembali "menunggu", dicoba lagi nanti.
class SyncQueue {
  const SyncQueue(this._queue, this._remote);

  final AttendanceQueueRepository _queue;
  final AttendanceRepository _remote;

  /// Sedang mengirim? Static agar berlaku untuk satu isolate, walau ada
  /// beberapa instance (mis. ProviderContainer milik workmanager), sehingga
  /// absen yang sama tidak terkirim dua kali bersamaan.
  static bool _running = false;

  /// Kirim semua absen berstatus menunggu.
  ///
  /// Mengembalikan hasil per id absen. Absen yang belum sempat terkirim
  /// (tidak ada sinyal) tidak ada di hasil — statusnya tetap "menunggu".
  /// Tidak pernah melempar exception.
  Future<Map<String, SyncResult>> call() async {
    if (_running) return {};
    _running = true;
    final results = <String, SyncResult>{};
    try {
      // Antrean hanya dikirim oleh akun yang membuatnya (SYNC-08).
      final userId = (await _queue.lastUserId()).valueOrNull;
      final hasToken = (await _queue.hasSession()).valueOrNull ?? false;
      if (userId == null || !hasToken) return results;

      final all = (await _queue.all(userId)).valueOrNull;
      if (all == null) return results;
      final waiting = unsentOf(all);

      // Absen sendiri dan absen oleh atasan memakai endpoint berbeda.
      final self = waiting.where((e) => e.kind == queueKindSelf).toList();
      final proxy = waiting.where((e) => e.kind == queueKindProxy).toList();
      results.addAll(await _send(queueKindSelf, self));
      results.addAll(await _send(queueKindProxy, proxy));
    } finally {
      _running = false;
    }
    return results;
  }

  Future<Map<String, SyncResult>> _send(String kind, List<QueuedEvent> items) async {
    final results = <String, SyncResult>{};
    if (items.isEmpty) return results;

    for (final e in items) {
      await _queue.setStatus(e.id, QueueStatus.sending);
    }

    switch (await _remote.sendEvents(kind, items)) {
      case Ok(value: final answers):
        for (final answer in answers) {
          final saved = answer.accepted
              ? await _queue.remove(answer.id)
              : await _queue.setStatus(
                  answer.id,
                  QueueStatus.rejected,
                  rejectReason: answer.message,
                );
          if (saved is Err) {
            // Antrean gagal diperbarui: kembalikan semua ke "menunggu".
            // Aman dikirim ulang — server mengenali id yang sama.
            await _resetToPending(items);
            return results;
          }
          results[answer.id] = answer;
        }
      case Err():
        // Tidak ada sinyal / server error: kembalikan ke "menunggu".
        await _resetToPending(items);
    }
    return results;
  }

  Future<void> _resetToPending(List<QueuedEvent> items) async {
    for (final e in items) {
      await _queue.setStatus(e.id, QueueStatus.pending);
    }
  }
}
