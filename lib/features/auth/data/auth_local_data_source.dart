import '../../../core/local_db.dart';
import '../../../core/token_storage.dart';
import 'auth_mapper.dart';

/// Penyimpanan sesi di HP: token (secure storage) dan cache profil.
///
/// Dibungkus kelas agar [AuthRepositoryImpl] bisa diuji tanpa plugin
/// secure storage / database.
class AuthLocalDataSource {
  const AuthLocalDataSource();

  /// Simpan hasil login: token, id pengguna (SYNC-08), dan cache 'me'
  /// agar profil tetap terbuka saat offline.
  Future<void> saveSession(LoginSession session, {required String userId}) async {
    await TokenStorage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await TokenStorage.saveUserId(userId);
    await LocalDb.saveCache('me', session.userJson);
  }

  /// Hapus token & cache (logout). user_id sengaja tetap disimpan.
  Future<void> clearSession() async {
    await TokenStorage.clearTokens();
    await LocalDb.clearCache();
  }

  Future<String?> readRefreshToken() => TokenStorage.readRefreshToken();

  Future<String?> readUserId() => TokenStorage.readUserId();
}
