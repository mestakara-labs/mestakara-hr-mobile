import '../../../../core/domain/failure.dart';
import '../../../../core/domain/result.dart';
import '../profile_entities.dart';
import '../profile_repository.dart';

/// Mengganti kata sandi setelah isian lolos pemeriksaan di HP (AUTH-12).
///
/// Dibuat sebagai use case (bukan langsung repository) karena aturan form
/// (wajib diisi, minimal 8 karakter, ulangan harus sama) perlu diuji
/// terpisah dari layar. Server tetap memeriksa ulang.
class ChangePassword {
  const ChangePassword(this._repository);

  final ProfileRepository _repository;

  Future<Result<void>> call(PasswordChange input) async {
    final error = validatePasswordChange(input);
    if (error != null) return Err(ValidationFailure(error));
    return _repository.changePassword(
      currentPassword: input.currentPassword,
      newPassword: input.newPassword,
    );
  }
}

/// Panjang minimal kata sandi baru.
const minPasswordLength = 8;

/// Pesan kesalahan isian, atau null bila boleh dikirim.
/// Urutan pemeriksaan sama dengan pesan yang dulu tampil di layar.
String? validatePasswordChange(PasswordChange input) {
  if (input.currentPassword.isEmpty) return 'Isi kata sandi saat ini.';
  if (input.newPassword.length < minPasswordLength) {
    return 'Kata sandi baru minimal $minPasswordLength karakter.';
  }
  if (input.newPassword != input.confirmation) {
    return 'Ulangi kata sandi baru belum sama.';
  }
  return null;
}
