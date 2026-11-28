import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../domain/approval_entities.dart';
import '../domain/approval_repository.dart';
import 'approval_remote_data_source.dart';

/// Rangkaian dependensi fitur persetujuan (DI lewat Riverpod).
/// Di tes, ganti dengan `approvalRepositoryProvider.overrideWithValue(...)`.
final approvalRemoteDataSourceProvider = Provider(
  (ref) => ApprovalRemoteDataSource(ref.watch(dioProvider)),
);

final approvalRepositoryProvider = Provider<ApprovalRepository>(
  (ref) => ApprovalRepositoryImpl(ref.watch(approvalRemoteDataSourceProvider)),
);

class ApprovalRepositoryImpl implements ApprovalRepository {
  const ApprovalRepositoryImpl(this._remote);

  final ApprovalRemoteDataSource _remote;

  @override
  Future<Result<ApprovalList>> list(String status) =>
      guard(() => _remote.list(status));

  @override
  Future<Result<ApprovalItem>> detail(String id) =>
      guard(() => _remote.detail(id));

  @override
  Future<Result<void>> approve(String id, {String? note}) =>
      guard(() => _remote.decide(id, decision: 'approve', note: note));

  @override
  Future<Result<void>> reject(
    String id, {
    required String reason,
    String? note,
  }) => guard(
    () => _remote.decide(id, decision: 'reject', reason: reason, note: note),
  );

  @override
  Future<Result<BulkDecisionResult>> approveAll(List<String> ids) =>
      guard(() => _remote.decideBulk(ids, decision: 'approve'));
}
