import '../../core/api_client.dart';
import '../../core/local_db.dart';
import '../../core/platform/device_identity.dart';
import '../../core/token_storage.dart';
import 'auth_models.dart';

/// Panggilan API untuk login, profil, logout, dan ganti kata sandi.
class AuthApi {
  /// POST /mobile/login (AUTH-01).
  /// Melempar [ApiException] (code 'device_bound' bila akun terikat HP lain).
  static Future<AppUser> login(String login, String password) async {
    try {
      final res = await Api.plain.post(
        '/mobile/login',
        data: {
          'login': login.trim(),
          'password': password,
          'device_id': await DeviceIdentity.deviceId(),
          'device_name': await DeviceIdentity.deviceName(),
        },
      );
      final data = res.data['data'];
      await TokenStorage.saveTokens(
        accessToken: data['access_token'],
        refreshToken: data['refresh_token'],
      );
      final user = AppUser.fromJson(data['user']);
      await TokenStorage.saveUserId(user.id);
      await LocalDb.saveCache('me', data['user']);
      return user;
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  /// GET /mobile/me — jika offline, pakai data profil terakhir dari cache.
  static Future<AppUser> me() async {
    final json = await cachedFetch('me', () async {
      final res = await Api.dio.get('/mobile/me');
      return res.data['data'];
    });
    return AppUser.fromJson(json);
  }

  /// POST /mobile/logout — token di HP tetap dihapus walau request gagal.
  static Future<void> logout() async {
    try {
      await Api.dio.post('/mobile/logout');
    } catch (_) {
      // Abaikan: token tetap dihapus dari HP.
    }
    await TokenStorage.clearTokens();
    await LocalDb.clearCache();
  }

  /// POST /mobile/change-password (AUTH-12).
  static Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await Api.dio.post(
        '/mobile/change-password',
        data: {
          'current_password': currentPassword,
          'new_password': newPassword,
          'new_password_confirmation': newPassword,
        },
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
