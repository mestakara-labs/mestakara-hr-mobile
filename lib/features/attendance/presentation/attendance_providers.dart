import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/attendance_queue_local_data_source.dart';
import '../data/attendance_queue_repository_impl.dart';
import '../data/attendance_repository_impl.dart';
import '../domain/attendance_entities.dart';
import '../domain/usecases/submit_clock.dart';
import '../domain/usecases/sync_queue.dart';

/// State layar absen sendiri. Kegagalan muncul sebagai AsyncValue.error
/// berisi Failure (ditampilkan oleh AsyncView).

/// Shift hari ini untuk layar absen.
final clockShiftProvider = FutureProvider.autoDispose<ShiftInfo?>(
  (ref) async => (await ref.watch(attendanceRepositoryProvider).todayShift()).valueOrThrow,
);

/// Riwayat per bulan. Kunci: "2026-10".
final historyProvider = FutureProvider.autoDispose.family<HistoryMonth, String>(
  (ref, month) async =>
      (await ref.watch(attendanceRepositoryProvider).history(month)).valueOrThrow,
);

/// Detail riwayat per tanggal. Kunci: "2026-10-28".
final historyDetailProvider = FutureProvider.autoDispose.family<HistoryDetail, String>(
  (ref, date) async =>
      (await ref.watch(attendanceRepositoryProvider).historyDetail(date)).valueOrThrow,
);

/// Isi antrean milik pengguna yang login. Otomatis dimuat ulang saat
/// antrean berubah (siapa pun yang mengubahnya).
///
/// Dipakai juga oleh beranda & absen bawahan lewat lib/app/providers.dart.
final queueProvider = FutureProvider<List<QueuedEvent>>((ref) async {
  void listener() => ref.invalidateSelf();
  AttendanceQueueLocalDataSource.changes.addListener(listener);
  ref.onDispose(() => AttendanceQueueLocalDataSource.changes.removeListener(listener));

  final queue = ref.watch(attendanceQueueRepositoryProvider);
  final userId = (await queue.lastUserId()).valueOrThrow;
  if (userId == null) return [];
  return (await queue.all(userId)).valueOrThrow;
});

/// Pengirim antrean absen (lihat [SyncQueue]).
///
/// Dibaca juga oleh workmanager di isolate terpisah lewat ProviderContainer
/// (background_sync.dart), jadi jangan bergantung pada ProviderScope/widget.
/// Di tes, ganti dengan `syncQueueProvider.overrideWithValue(...)`.
final syncQueueProvider = Provider(
  (ref) => SyncQueue(
    ref.watch(attendanceQueueRepositoryProvider),
    ref.watch(attendanceRepositoryProvider),
  ),
);

/// Penyimpan & pengirim absen sendiri (lihat [SubmitClock]).
final submitClockProvider = Provider(
  (ref) => SubmitClock(
    ref.watch(attendanceQueueRepositoryProvider),
    syncNow: ref.watch(syncQueueProvider).call,
    newId: const Uuid().v4,
  ),
);
