import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../domain/organization_entities.dart';
import '../domain/organization_repository.dart';
import 'organization_remote_data_source.dart';

/// Rangkaian dependensi fitur organisasi (DI lewat Riverpod).
/// Di tes, ganti dengan `organizationRepositoryProvider.overrideWithValue(...)`.
final organizationRemoteDataSourceProvider = Provider(
  (ref) => OrganizationRemoteDataSource(ref.watch(dioProvider)),
);

final organizationRepositoryProvider = Provider<OrganizationRepository>(
  (ref) => OrganizationRepositoryImpl(
    ref.watch(organizationRemoteDataSourceProvider),
  ),
);

class OrganizationRepositoryImpl implements OrganizationRepository {
  const OrganizationRepositoryImpl(this._remote);

  final OrganizationRemoteDataSource _remote;

  @override
  Future<Result<WorkGroup?>> workGroup() => guard(_remote.workGroup);

  @override
  Future<Result<AssignmentHistory>> assignmentHistory() =>
      guard(_remote.assignmentHistory);

  @override
  Future<Result<OrgChart>> organization() => guard(_remote.organization);
}
