import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/failure.dart';
import '../../../core/domain/result.dart';
import '../domain/auth_entities.dart';
import '../domain/auth_repository.dart';
import 'auth_local_data_source.dart';
import 'auth_mapper.dart';
import 'auth_remote_data_source.dart';

/// Rangkaian dependensi fitur auth (DI lewat Riverpod).
/// Di tes, ganti dengan `authRepositoryProvider.overrideWithValue(...)`.
final authRemoteDataSourceProvider = Provider(
  (ref) => AuthRemoteDataSource(ref.watch(dioProvider), ref.watch(plainDioProvider)),
);

final authLocalDataSourceProvider = Provider((ref) => const AuthLocalDataSource());

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(
    ref.watch(authRemoteDataSourceProvider),
    ref.watch(authLocalDataSourceProvider),
  ),
);

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remote, this._local);

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  @override
  Future<Result<AppUser>> login({
    required String login,
    required String password,
  }) => guard(() async {
    final LoginSession session;
    try {
      session = await _remote.login(login: login, password: password);
    } catch (e) {
      // 401 saat login = kata sandi salah, bukan sesi berakhir: tampilkan
      // pesan dari server, jangan diubah menjadi UnauthorizedFailure.
      final api = ApiException.from(e);
      if (api.statusCode == 401) {
        throw ServerFailure(api.message, code: api.code, statusCode: 401, data: api.data);
      }
      rethrow;
    }
    final user = appUserFromJson(session.userJson);
    await _local.saveSession(session, userId: user.id);
    return user;
  });

  @override
  Future<Result<AppUser>> me() => guard(_remote.me);

  @override
  Future<Result<void>> logout() => guard(() async {
    try {
      await _remote.logout();
    } catch (_) {
      // Abaikan: token tetap dihapus dari HP.
    }
    await _local.clearSession();
  });

  @override
  Future<Result<bool>> hasSavedSession() =>
      guard(() async => await _local.readRefreshToken() != null);

  @override
  Future<Result<String?>> lastUserId() => guard(_local.readUserId);
}
