import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Menyimpan token login di flutter_secure_storage (AUTH-10).
///
/// Access token berumur 1 jam, refresh token 30 hari (AUTH-04).
/// Kata sandi TIDAK pernah disimpan.
class TokenStorage {
  static const _storage = FlutterSecureStorage();

  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';
  static const _userIdKey = 'user_id';

  static Future<String?> readAccessToken() => _storage.read(key: _accessKey);
  static Future<String?> readRefreshToken() => _storage.read(key: _refreshKey);

  /// Id pengguna terakhir yang login. Dipakai untuk memastikan antrean absen
  /// hanya dikirim oleh akun yang sama (SYNC-08).
  static Future<String?> readUserId() => _storage.read(key: _userIdKey);

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
  }

  static Future<void> saveUserId(String userId) =>
      _storage.write(key: _userIdKey, value: userId);

  /// Hapus token (logout / sesi berakhir). user_id sengaja tidak dihapus.
  static Future<void> clearTokens() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
