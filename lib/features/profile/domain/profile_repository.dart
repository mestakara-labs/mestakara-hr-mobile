import '../../../core/domain/result.dart';
import 'profile_entities.dart';

/// Kontrak data profil. Implementasi: data/profile_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class ProfileRepository {
  /// GET /mobile/profile — disimpan di HP agar tetap bisa dibuka offline.
  Future<Result<PersonalData>> personalData();

  /// POST /mobile/change-password (AUTH-12).
  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
