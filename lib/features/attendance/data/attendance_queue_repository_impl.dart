import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../../../core/platform/device_identity.dart';
import '../domain/attendance_entities.dart';
import '../domain/attendance_queue_repository.dart';
import 'attendance_mapper.dart';
import 'attendance_queue_local_data_source.dart';

/// Rangkaian dependensi antrean absen di HP (DI lewat Riverpod).
/// Di tes, ganti dengan `attendanceQueueRepositoryProvider.overrideWithValue(...)`.
final attendanceQueueLocalDataSourceProvider = Provider(
  (ref) => AttendanceQueueLocalDataSource(),
);

final attendanceQueueRepositoryProvider = Provider<AttendanceQueueRepository>(
  (ref) => AttendanceQueueRepositoryImpl(ref.watch(attendanceQueueLocalDataSourceProvider)),
);

class AttendanceQueueRepositoryImpl implements AttendanceQueueRepository {
  /// [deviceId] bisa diganti di tes (aslinya dari secure storage).
  AttendanceQueueRepositoryImpl(this._local, {Future<String> Function()? deviceId})
    : _deviceId = deviceId ?? DeviceIdentity.deviceId;

  final AttendanceQueueLocalDataSource _local;
  final Future<String> Function() _deviceId;

  @override
  Future<Result<String?>> lastUserId() => guard(_local.lastUserId);

  @override
  Future<Result<bool>> hasSession() => guard(_local.hasSession);

  @override
  Future<Result<List<QueuedEvent>>> all(String userId) => guard(() => _local.all(userId));

  @override
  Future<Result<void>> add(QueuedEvent event) => guard(() => _local.add(event));

  @override
  Future<Result<void>> addClock(ClockEvent event) => guard(() async {
    await _local.add(clockEventToQueued(event, deviceId: await _deviceId()));
  });

  @override
  Future<Result<void>> replaceClock(ClockEvent event) => guard(() async {
    await _local.replace(clockEventToQueued(event, deviceId: await _deviceId()));
  });

  @override
  Future<Result<void>> setStatus(String id, QueueStatus status, {String? rejectReason}) =>
      guard(() => _local.setStatus(id, status, rejectReason: rejectReason));

  @override
  Future<Result<void>> remove(String id) => guard(() => _local.remove(id));
}
