import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../domain/attendance_entities.dart';
import '../domain/attendance_repository.dart';
import 'attendance_remote_data_source.dart';

/// Rangkaian dependensi absen ke server (DI lewat Riverpod).
/// Di tes, ganti dengan `attendanceRepositoryProvider.overrideWithValue(...)`.
final attendanceRemoteDataSourceProvider = Provider(
  (ref) => AttendanceRemoteDataSource(ref.watch(dioProvider)),
);

final attendanceRepositoryProvider = Provider<AttendanceRepository>(
  (ref) => AttendanceRepositoryImpl(ref.watch(attendanceRemoteDataSourceProvider)),
);

class AttendanceRepositoryImpl implements AttendanceRepository {
  const AttendanceRepositoryImpl(this._remote);

  final AttendanceRemoteDataSource _remote;

  @override
  Future<Result<ShiftInfo?>> todayShift() => guard(_remote.todayShift);

  @override
  Future<Result<HistoryMonth>> history(String month) => guard(() => _remote.history(month));

  @override
  Future<Result<HistoryDetail>> historyDetail(String date) =>
      guard(() => _remote.historyDetail(date));

  @override
  Future<Result<List<SyncResult>>> sendEvents(String kind, List<QueuedEvent> events) =>
      guard(() => _remote.sendEvents(kind, events));
}
