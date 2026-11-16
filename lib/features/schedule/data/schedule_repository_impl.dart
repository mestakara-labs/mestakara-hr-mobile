import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../domain/schedule_entities.dart';
import '../domain/schedule_repository.dart';
import 'schedule_remote_data_source.dart';

/// Rangkaian dependensi fitur jadwal shift (DI lewat Riverpod).
/// Di tes, ganti dengan `scheduleRepositoryProvider.overrideWithValue(...)`.
final scheduleRemoteDataSourceProvider = Provider(
  (ref) => ScheduleRemoteDataSource(ref.watch(dioProvider)),
);

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ScheduleRepositoryImpl(ref.watch(scheduleRemoteDataSourceProvider)),
);

class ScheduleRepositoryImpl implements ScheduleRepository {
  const ScheduleRepositoryImpl(this._remote);

  final ScheduleRemoteDataSource _remote;

  @override
  Future<Result<ScheduleRange>> range(DateTime from, DateTime to) =>
      guard(() => _remote.range(from, to));

  @override
  Future<Result<ScheduleDay?>> day(DateTime date) =>
      guard(() async => (await _remote.range(date, date)).dayOf(date));
}
