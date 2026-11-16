import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../domain/proxy_attendance_entities.dart';
import '../domain/proxy_attendance_repository.dart';
import 'proxy_attendance_queue_data_source.dart';
import 'proxy_attendance_remote_data_source.dart';

/// Rangkaian dependensi fitur absen oleh atasan (DI lewat Riverpod).
/// Di tes, ganti dengan `proxyAttendanceRepositoryProvider.overrideWithValue(...)`.
final proxyAttendanceRemoteDataSourceProvider = Provider(
  (ref) => ProxyAttendanceRemoteDataSource(ref.watch(dioProvider)),
);

final proxyAttendanceQueueDataSourceProvider = Provider(
  (ref) => ProxyAttendanceQueueDataSource(
    ref.watch(sharedAttendanceQueueProvider),
    ref.watch(syncAttendanceProvider),
  ),
);

final proxyAttendanceRepositoryProvider = Provider<ProxyAttendanceRepository>(
  (ref) => ProxyAttendanceRepositoryImpl(
    ref.watch(proxyAttendanceRemoteDataSourceProvider),
    ref.watch(proxyAttendanceQueueDataSourceProvider),
  ),
);

class ProxyAttendanceRepositoryImpl implements ProxyAttendanceRepository {
  const ProxyAttendanceRepositoryImpl(this._remote, this._queue);

  final ProxyAttendanceRemoteDataSource _remote;
  final ProxyAttendanceQueueDataSource _queue;

  @override
  Future<Result<SubordinatePage>> subordinates({
    required SubordinateFilter filter,
    String search = '',
    int page = 1,
  }) => guard(() => _remote.subordinates(filter: filter, search: search, page: page));

  /// Gabungan dua sumber:
  ///  1. yang sudah diterima server,
  ///  2. yang masih di antrean HP (menunggu sinyal / ditolak).
  @override
  Future<Result<List<RecordedEvent>>> recorded(DateTime date) => guard(() async {
    List<RecordedEvent> fromServer;
    try {
      fromServer = await _remote.recorded(date);
    } catch (_) {
      fromServer = []; // offline: tampilkan isi antrean saja
    }
    final fromQueue = await _queue.recorded(date);

    final all = [...fromServer, ...fromQueue];
    all.sort((a, b) => b.time.compareTo(a.time)); // terbaru di atas
    return all;
  });

  @override
  Future<Result<Map<String, ProxySendResult>>> submit(List<ProxyEntry> entries) =>
      guard(() => _queue.enqueueAndSync(entries));
}
