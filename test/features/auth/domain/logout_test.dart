import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_repository.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/usecases/logout.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements AuthRepository {}

void main() {
  late _MockRepo repo;

  setUp(() => repo = _MockRepo());

  Logout logoutWith(int unsent) =>
      Logout(repo, unsentCount: (_) async => unsent);

  test('masih ada absen tertunda -> ditolak, token tidak dihapus', () async {
    final unsent = await logoutWith(3)('7');
    expect(unsent, 3);
    verifyZeroInteractions(repo);
  });

  test('antrean kosong -> logout, kembali 0', () async {
    when(() => repo.logout()).thenAnswer((_) async => const Ok(null));
    expect(await logoutWith(0)('7'), 0);
    verify(() => repo.logout()).called(1);
  });

  test('tanpa pengguna -> langsung logout tanpa cek antrean', () async {
    var checked = false;
    when(() => repo.logout()).thenAnswer((_) async => const Ok(null));
    final logout = Logout(
      repo,
      unsentCount: (_) async {
        checked = true;
        return 5;
      },
    );
    expect(await logout(null), 0);
    expect(checked, isFalse);
  });

  test('token gagal dihapus -> Failure dilempar', () async {
    when(() => repo.logout()).thenAnswer((_) async => const Err(UnexpectedFailure()));
    expect(() => logoutWith(0)('7'), throwsA(isA<UnexpectedFailure>()));
  });
}
