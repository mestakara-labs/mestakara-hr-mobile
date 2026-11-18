import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../domain/leave_entities.dart';
import '../domain/leave_repository.dart';
import 'leave_remote_data_source.dart';

/// Rangkaian dependensi fitur izin & cuti (DI lewat Riverpod).
/// Di tes, ganti dengan `leaveRepositoryProvider.overrideWithValue(...)`.
final leaveRemoteDataSourceProvider = Provider(
  (ref) => LeaveRemoteDataSource(ref.watch(dioProvider)),
);

final leaveRepositoryProvider = Provider<LeaveRepository>(
  (ref) => LeaveRepositoryImpl(ref.watch(leaveRemoteDataSourceProvider)),
);

class LeaveRepositoryImpl implements LeaveRepository {
  const LeaveRepositoryImpl(this._remote);

  final LeaveRemoteDataSource _remote;

  @override
  Future<Result<LeaveSummary>> summary() => guard(_remote.summary);

  @override
  Future<Result<List<LeaveType>>> types() => guard(_remote.types);

  @override
  Future<Result<List<LeaveRequest>>> requests() => guard(_remote.requests);

  @override
  Future<Result<List<Substitute>>> substitutes() => guard(_remote.substitutes);

  @override
  Future<Result<void>> submit(LeaveSubmission submission) =>
      guard(() => _remote.submit(submission));

  @override
  Future<Result<void>> cancel(String id) => guard(() => _remote.cancel(id));
}
