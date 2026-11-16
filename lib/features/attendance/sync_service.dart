import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../../core/api_client.dart';
import '../../core/token_storage.dart';
import 'attendance_queue.dart';

/// Hasil pengiriman satu absen.
class SyncResult {
  SyncResult({required this.accepted, this.message, this.data = const {}});

  /// true = diterima server. false = ditolak server.
  final bool accepted;

  /// Alasan penolakan dari server.
  final String? message;

  /// Jawaban lengkap server untuk absen ini.
  final Map<String, dynamic> data;
}

/// Mengirim antrean absen ke server (PRD 4.7).
///
/// Dipicu dari:
///  - setelah absen dibuat (langsung dicoba kirim),
///  - koneksi kembali & aplikasi dibuka lagi (lihat app.dart),
///  - setiap 15 menit lewat workmanager (lihat [registerBackgroundSync]),
///  - tombol "Kirim Sekarang" di layar Absen Tertunda.
class SyncService {
  static bool _running = false;

  /// Kirim semua absen berstatus menunggu.
  ///
  /// Mengembalikan hasil per id absen. Absen yang belum sempat terkirim
  /// (tidak ada sinyal) tidak ada di hasil — statusnya tetap "menunggu".
  static Future<Map<String, SyncResult>> syncNow() async {
    if (_running) return {};
    _running = true;
    final results = <String, SyncResult>{};
    try {
      // Antrean hanya dikirim oleh akun yang membuatnya (SYNC-08).
      final userId = await TokenStorage.readUserId();
      final hasToken = await TokenStorage.readRefreshToken() != null;
      if (userId == null || !hasToken) return results;

      final waiting = (await AttendanceQueue.all(userId))
          .where((e) => e.status != QueueStatus.rejected)
          .toList();

      // Absen sendiri dan absen oleh atasan memakai endpoint berbeda.
      final self = waiting.where((e) => e.kind == 'self').toList();
      final proxy = waiting.where((e) => e.kind == 'proxy').toList();
      results.addAll(await _send('/mobile/attendance-events', self));
      results.addAll(await _send('/mobile/subordinate-attendance-events', proxy));
    } finally {
      _running = false;
    }
    return results;
  }

  static Future<Map<String, SyncResult>> _send(
    String endpoint,
    List<QueuedEvent> items,
  ) async {
    final results = <String, SyncResult>{};
    if (items.isEmpty) return results;

    for (final e in items) {
      await AttendanceQueue.setStatus(e.id, QueueStatus.sending);
    }

    try {
      final res = await Api.dio.post(
        endpoint,
        data: {'events': items.map((e) => e.payload).toList()},
      );
      final answers = (res.data['data'] as List).cast<Map<String, dynamic>>();
      for (final answer in answers) {
        final id = answer['id'].toString();
        if (answer['status'] == 'accepted') {
          await AttendanceQueue.remove(id);
          results[id] = SyncResult(accepted: true, data: answer);
        } else {
          final reason = (answer['message'] ?? 'Ditolak server').toString();
          await AttendanceQueue.setStatus(id, QueueStatus.rejected, rejectReason: reason);
          results[id] = SyncResult(accepted: false, message: reason, data: answer);
        }
      }
    } catch (_) {
      // Tidak ada sinyal / server error: kembalikan ke "menunggu".
      for (final e in items) {
        await AttendanceQueue.setStatus(e.id, QueueStatus.pending);
      }
    }
    return results;
  }
}

// ------------------------------------------------------- sinkron background

const _taskName = 'mestakara-sync-attendance';

/// Daftarkan sinkronisasi berkala (minimal 15 menit di Android, SYNC-02).
Future<void> registerBackgroundSync() async {
  await Workmanager().initialize(backgroundSyncDispatcher);
  await Workmanager().registerPeriodicTask(
    _taskName,
    _taskName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

/// Dijalankan Android di latar belakang (isolate terpisah).
@pragma('vm:entry-point')
void backgroundSyncDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    await SyncService.syncNow();
    return true;
  });
}
