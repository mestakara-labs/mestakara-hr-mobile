import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../domain/overtime_entities.dart';
import '../domain/overtime_repository.dart';
import 'overtime_remote_data_source.dart';

/// Rangkaian dependensi fitur lembur (DI lewat Riverpod).
/// Di tes, ganti dengan `overtimeRepositoryProvider.overrideWithValue(...)`.
final overtimeRemoteDataSourceProvider = Provider(
  (ref) => OvertimeRemoteDataSource(ref.watch(dioProvider)),
);

final overtimeRepositoryProvider = Provider<OvertimeRepository>(
  (ref) => OvertimeRepositoryImpl(ref.watch(overtimeRemoteDataSourceProvider)),
);

class OvertimeRepositoryImpl implements OvertimeRepository {
  const OvertimeRepositoryImpl(this._remote);

  final OvertimeRemoteDataSource _remote;

  @override
  Future<Result<OvertimeMonth>> month(DateTime month) =>
      guard(() => _remote.month(month));

  @override
  Future<Result<void>> create(OvertimeSubmission submission) =>
      guard(() => _remote.create(submission));
}
