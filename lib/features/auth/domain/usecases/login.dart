import '../../../../core/domain/failure.dart';
import '../../../../core/domain/result.dart';
import '../auth_entities.dart';
import '../auth_repository.dart';

/// Masuk setelah isian lolos pemeriksaan di HP (AUTH-01).
///
/// Dibuat sebagai use case karena aturan isian (keduanya wajib, pengenal
/// akun dirapikan dari spasi) perlu diuji terpisah dari layar.
class Login {
  const Login(this._repository);

  final AuthRepository _repository;

  Future<Result<AppUser>> call({
    required String login,
    required String password,
  }) async {
    final error = validateLoginInput(login: login, password: password);
    if (error != null) return Err(ValidationFailure(error));
    // Kata sandi tidak dirapikan: spasi bisa jadi bagian dari kata sandi.
    return _repository.login(login: login.trim(), password: password);
  }
}

/// Pesan kesalahan isian login, atau null bila boleh dikirim.
String? validateLoginInput({required String login, required String password}) {
  if (login.trim().isEmpty || password.isEmpty) {
    return 'Isi pengenal akun dan kata sandi.';
  }
  return null;
}
