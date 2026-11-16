import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_entities.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_repository.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/usecases/login.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements AuthRepository {}

const _user = AppUser(
  id: '1',
  name: 'Siti',
  username: 'siti.rahma',
  email: '',
  nik: '',
  registrationNumber: '',
  positionName: '',
  subUnitName: '',
  employmentStatus: '',
  workGroupName: '-',
  supervisorName: '-',
  capabilities: Capabilities(
    canClockSelf: true,
    canClockForSubordinates: false,
    canApprove: false,
    canSelfService: false,
  ),
);

void main() {
  group('validateLoginInput', () {
    const message = 'Isi pengenal akun dan kata sandi.';

    test('pengenal akun kosong', () {
      expect(validateLoginInput(login: '', password: '123456'), message);
    });

    test('pengenal akun hanya spasi', () {
      expect(validateLoginInput(login: '   ', password: '123456'), message);
    });

    test('kata sandi kosong', () {
      expect(validateLoginInput(login: 'siti.rahma', password: ''), message);
    });

    test('lengkap -> boleh dikirim', () {
      expect(validateLoginInput(login: 'siti.rahma', password: '123456'), isNull);
    });
  });

  group('Login', () {
    late _MockRepo repo;

    setUp(() => repo = _MockRepo());

    test('isian kosong -> ValidationFailure, repository tidak dipanggil', () async {
      final r = await Login(repo)(login: '', password: '');
      expect((r as Err).failure, isA<ValidationFailure>());
      verifyZeroInteractions(repo);
    });

    test('pengenal akun dirapikan, kata sandi dikirim apa adanya', () async {
      when(
        () => repo.login(
          login: any(named: 'login'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => const Ok(_user));

      final r = await Login(repo)(login: '  siti.rahma ', password: ' 123456 ');

      expect(r.valueOrNull?.id, '1');
      verify(() => repo.login(login: 'siti.rahma', password: ' 123456 ')).called(1);
    });

    test('kegagalan server diteruskan apa adanya', () async {
      when(
        () => repo.login(
          login: any(named: 'login'),
          password: any(named: 'password'),
        ),
      ).thenAnswer(
        (_) async => const Err(ServerFailure('Terikat HP lain.', code: 'device_bound')),
      );

      final r = await Login(repo)(login: 'hp.lain', password: '123456');

      expect(((r as Err).failure as ServerFailure).code, 'device_bound');
    });
  });
}
