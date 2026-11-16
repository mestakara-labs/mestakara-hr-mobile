import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../domain/profile_entities.dart';
import '../domain/profile_repository.dart';
import 'profile_remote_data_source.dart';

/// Rangkaian dependensi fitur profil (DI lewat Riverpod).
/// Di tes, ganti dengan `profileRepositoryProvider.overrideWithValue(...)`.
final profileRemoteDataSourceProvider = Provider(
  (ref) => ProfileRemoteDataSource(ref.watch(dioProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepositoryImpl(ref.watch(profileRemoteDataSourceProvider)),
);

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._remote);

  final ProfileRemoteDataSource _remote;

  @override
  Future<Result<PersonalData>> personalData() => guard(_remote.personalData);

  @override
  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => guard(
    () => _remote.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    ),
  );
}
