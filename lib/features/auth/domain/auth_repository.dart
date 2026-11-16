import '../../../core/domain/failure.dart';
import '../../../core/domain/result.dart';
import 'auth_entities.dart';

/// Kontrak data login & sesi. Implementasi: data/auth_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class AuthRepository {
  /// POST /mobile/login (AUTH-01). Token & profil disimpan di HP bila berhasil.
  /// Akun terikat HP lain → [ServerFailure] dengan code 'device_bound'.
  Future<Result<AppUser>> login({required String login, required String password});

  /// GET /mobile/me — jika offline, pakai data profil terakhir dari cache.
  Future<Result<AppUser>> me();

  /// POST /mobile/logout — token di HP tetap dihapus walau request gagal.
  Future<Result<void>> logout();

  /// Ada sesi tersimpan di HP (refresh token)?
  Future<Result<bool>> hasSavedSession();

  /// Id pengguna terakhir yang login, walau tokennya sudah dihapus (SYNC-08).
  Future<Result<String?>> lastUserId();
}
