import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/failure.dart';
import '../../../core/domain/result.dart';
import '../domain/overtime_entities.dart';
import '../domain/overtime_repository.dart';
import 'overtime_mapper.dart';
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
  Future<Result<SubordinateProposals>> subordinateProposals(DateTime month) =>
      guard(() => _remote.subordinateProposals(month));

  @override
  Future<Result<OvertimeCandidates>> candidates(
    DateTime date, {
    String? startTime,
    String? endTime,
  }) => guard(
    () => _remote.candidates(date, startTime: startTime, endTime: endTime),
  );

  @override
  Future<Result<OvertimeBatch>> batch(String batchId) =>
      guard(() => _remote.batch(batchId));

  @override
  Future<Result<OvertimeSubmitOutcome>> create(
    OvertimeSubmission submission,
  ) async {
    final result = await guard(() => _remote.create(submission));
    return switch (result) {
      Ok(:final value) => Ok(OvertimeSubmitted(value)),
      // 422 overtime_conflict: tidak ada dokumen dibuat; layar menawarkan
      // "Lanjutkan tanpa ..." (kirim ulang tanpa karyawan itu).
      Err(failure: ServerFailure(code: 'overtime_conflict', :final data))
          when overtimeConflictsFromErrorData(data).isNotEmpty =>
        Ok(OvertimeConflicted(overtimeConflictsFromErrorData(data))),
      Err(:final failure) => Err(failure),
    };
  }
}
