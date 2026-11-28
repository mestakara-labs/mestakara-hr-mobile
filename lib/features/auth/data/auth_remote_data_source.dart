import 'package:dio/dio.dart';

import '../../../core/local_db.dart';
import '../../../core/platform/device_identity.dart';
import '../domain/auth_entities.dart';
import 'auth_mapper.dart';

/// Panggilan API untuk login, profil, dan logout.
///
/// Boleh melempar exception (DioException, error parsing); semuanya
/// diterjemahkan menjadi Failure oleh [AuthRepositoryImpl].
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio, this._plainDio);

  /// Dio ber-token (me, logout).
  final Dio _dio;

  /// Dio tanpa interceptor token: login belum punya token, dan jawaban 401
  /// di sini berarti kata sandi salah, bukan sesi berakhir.
  final Dio _plainDio;

  /// POST /mobile/login (AUTH-01).
  /// Akun terikat HP lain → error 403 dengan code 'device_bound'.
  Future<LoginSession> login({
    required String login,
    required String password,
  }) async {
    final res = await _plainDio.post(
      '/mobile/login',
      data: loginToFields(
        login: login,
        password: password,
        deviceId: await DeviceIdentity.deviceId(),
        deviceName: await DeviceIdentity.deviceName(),
        platform: DeviceIdentity.platform(),
        osVersion: await DeviceIdentity.osVersion(),
        appVersion: await DeviceIdentity.appVersion(),
      ),
    );
    return loginSessionFromJson(Map<String, dynamic>.from(res.data['data']));
  }

  /// GET /mobile/me — jika offline, pakai data profil terakhir dari cache.
  Future<AppUser> me() async {
    final json = await cachedFetch('me', () async {
      final res = await _dio.get('/mobile/me');
      return res.data['data'];
    });
    return appUserFromJson(Map<String, dynamic>.from(json));
  }

  /// POST /mobile/logout.
  Future<void> logout() async {
    await _dio.post('/mobile/logout');
  }
}
