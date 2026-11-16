import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/profile/domain/profile_entities.dart';
import 'package:mestakara_hr_mobile/features/profile/domain/profile_repository.dart';
import 'package:mestakara_hr_mobile/features/profile/domain/usecases/change_password.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements ProfileRepository {}

PasswordChange _input({
  String current = 'lama123',
  String next = 'baru12345',
  String? confirm,
}) => PasswordChange(
  currentPassword: current,
  newPassword: next,
  confirmation: confirm ?? next,
);

void main() {
  group('validatePasswordChange', () {
    test('kata sandi saat ini kosong', () {
      expect(
        validatePasswordChange(_input(current: '')),
        'Isi kata sandi saat ini.',
      );
    });

    test('kata sandi baru kurang dari 8 karakter', () {
      expect(
        validatePasswordChange(_input(next: '1234567')),
        'Kata sandi baru minimal 8 karakter.',
      );
    });

    test('tepat 8 karakter boleh', () {
      expect(validatePasswordChange(_input(next: '12345678')), isNull);
    });

    test('ulangan tidak sama', () {
      expect(
        validatePasswordChange(_input(confirm: 'baru12346')),
        'Ulangi kata sandi baru belum sama.',
      );
    });

    test('urutan pesan: kolom pertama yang salah lebih dulu', () {
      expect(
        validatePasswordChange(_input(current: '', next: '1', confirm: '2')),
        'Isi kata sandi saat ini.',
      );
    });
  });

  group('ChangePassword', () {
    late _MockRepo repo;

    setUp(() => repo = _MockRepo());

    test('isian tidak valid -> ValidationFailure, repository tidak dipanggil', () async {
      final r = await ChangePassword(repo)(_input(next: 'pendek'));
      final failure = (r as Err).failure;
      expect(failure, isA<ValidationFailure>());
      expect(failure.message, 'Kata sandi baru minimal 8 karakter.');
      verifyZeroInteractions(repo);
    });

    test('isian valid -> diteruskan ke repository', () async {
      when(
        () => repo.changePassword(
          currentPassword: any(named: 'currentPassword'),
          newPassword: any(named: 'newPassword'),
        ),
      ).thenAnswer((_) async => const Ok(null));

      final r = await ChangePassword(repo)(_input());

      expect(r, isA<Ok<void>>());
      verify(
        () => repo.changePassword(
          currentPassword: 'lama123',
          newPassword: 'baru12345',
        ),
      ).called(1);
    });
  });
}
