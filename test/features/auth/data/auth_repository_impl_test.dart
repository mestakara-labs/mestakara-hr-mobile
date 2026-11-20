import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/auth/data/auth_local_data_source.dart';
import 'package:mestakara_hr_mobile/features/auth/data/auth_mapper.dart';
import 'package:mestakara_hr_mobile/features/auth/data/auth_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/auth/data/auth_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements AuthRemoteDataSource {}

class _MockLocal extends Mock implements AuthLocalDataSource {}

DioException _http(int status, String message, {String? code}) {
  final options = RequestOptions(path: '/mobile/login');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: options,
      statusCode: status,
      data: {'message': message, if (code != null) 'code': code},
    ),
  );
}

const _userJson = <String, dynamic>{
  'id': 7,
  'name': 'Siti Rahma',
  'username': 'siti.rahma',
  'capabilities': {'can_clock_self': true},
};

const _session = LoginSession(
  accessToken: 'akses',
  refreshToken: 'segar',
  userJson: _userJson,
);

const _user = AppUser(
  id: '7',
  name: 'Siti Rahma',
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
  late _MockRemote remote;
  late _MockLocal local;
  late AuthRepositoryImpl repo;

  setUpAll(() => registerFallbackValue(_session));

  setUp(() {
    remote = _MockRemote();
    local = _MockLocal();
    repo = AuthRepositoryImpl(remote, local);
  });

  void stubLogin(Future<LoginSession> Function() answer) {
    when(
      () => remote.login(
        login: any(named: 'login'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) => answer());
  }

  group('login', () {
    test('berhasil -> Ok dan sesi disimpan di HP', () async {
      stubLogin(() async => _session);
      when(
        () => local.saveSession(any(), userId: any(named: 'userId')),
      ).thenAnswer((_) async {});

      final r = await repo.login(login: 'siti.rahma', password: '123456');

      expect(r.valueOrNull?.id, '7');
      expect(r.valueOrNull?.capabilities.canClockSelf, isTrue);
      verify(() => local.saveSession(_session, userId: '7')).called(1);
    });

    test('tanpa koneksi -> NetworkFailure, sesi tidak disimpan', () async {
      stubLogin(
        () => throw DioException(
          requestOptions: RequestOptions(path: '/'),
          type: DioExceptionType.connectionError,
        ),
      );
      final r = await repo.login(login: 'siti.rahma', password: '123456');
      expect((r as Err).failure, isA<NetworkFailure>());
      verifyZeroInteractions(local);
    });

    test('kata sandi salah -> ServerFailure dengan pesan backend', () async {
      stubLogin(() => throw _http(422, 'Pengenal akun atau kata sandi salah.'));
      final r = await repo.login(login: 'siti.rahma', password: 'salah');
      final failure = (r as Err).failure;
      expect(failure, isA<ServerFailure>());
      expect(failure.message, 'Pengenal akun atau kata sandi salah.');
    });

    test('akun terikat HP lain -> ServerFailure code device_bound', () async {
      stubLogin(
        () => throw _http(403, 'Satu akun hanya untuk satu HP.', code: 'device_bound'),
      );
      final r = await repo.login(login: 'hp.lain', password: '123456');
      final failure = (r as Err).failure as ServerFailure;
      expect(failure.code, 'device_bound');
      expect(failure.statusCode, 403);
      expect(failure.message, 'Satu akun hanya untuk satu HP.');
    });

    test('401 saat login tetap menampilkan pesan server, bukan sesi berakhir', () async {
      stubLogin(() => throw _http(401, 'Kata sandi salah.'));
      final r = await repo.login(login: 'siti.rahma', password: 'salah');
      final failure = (r as Err).failure;
      expect(failure, isA<ServerFailure>());
      expect(failure.message, 'Kata sandi salah.');
    });

    test('data rusak -> UnexpectedFailure', () async {
      stubLogin(() => throw TypeError());
      final r = await repo.login(login: 'siti.rahma', password: '123456');
      expect((r as Err).failure, isA<UnexpectedFailure>());
    });
  });

  group('me', () {
    test('berhasil -> Ok', () async {
      when(() => remote.me()).thenAnswer((_) async => _user);
      final r = await repo.me();
      expect(r.valueOrNull?.name, 'Siti Rahma');
    });

    test('401 -> UnauthorizedFailure', () async {
      when(() => remote.me()).thenThrow(_http(401, 'Unauthenticated.'));
      final r = await repo.me();
      expect((r as Err).failure, isA<UnauthorizedFailure>());
    });

    test('data rusak -> UnexpectedFailure', () async {
      when(() => remote.me()).thenThrow(TypeError());
      final r = await repo.me();
      expect((r as Err).failure, isA<UnexpectedFailure>());
    });
  });

  group('logout', () {
    test('request gagal -> token tetap dihapus, Ok', () async {
      when(() => remote.logout()).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/'),
          type: DioExceptionType.connectionError,
        ),
      );
      when(() => local.clearSession()).thenAnswer((_) async {});

      final r = await repo.logout();

      expect(r, isA<Ok<void>>());
      verify(() => local.clearSession()).called(1);
    });
  });

  group('sesi tersimpan', () {
    test('ada refresh token -> true', () async {
      when(() => local.readRefreshToken()).thenAnswer((_) async => 'segar');
      expect((await repo.hasSavedSession()).valueOrNull, isTrue);
    });

    test('tanpa refresh token -> false', () async {
      when(() => local.readRefreshToken()).thenAnswer((_) async => null);
      expect((await repo.hasSavedSession()).valueOrNull, isFalse);
    });
  });

  group('mapper', () {
    test('kolom kosong diisi bawaan, kemampuan hanya true bila true', () {
      final u = appUserFromJson({
        'id': 12,
        'name': 'Budi',
        'capabilities': {'can_approve': true, 'can_clock_self': 'ya'},
        'device': {'name': 'Samsung A14', 'bound_at': '2026-01-05'},
      });
      expect(u.id, '12');
      expect(u.email, '');
      expect(u.workGroupName, '-');
      expect(u.capabilities.canApprove, isTrue);
      expect(u.capabilities.canClockSelf, isFalse);
      expect(u.capabilities.hasNoAttendance, isTrue);
      expect(u.deviceName, 'Samsung A14');
      expect(u.deviceBoundAt, DateTime(2026, 1, 5));
    });

    test('body login menyertakan identitas HP', () {
      expect(
        loginToFields(
          login: 'siti.rahma',
          password: 'rahasia',
          deviceId: 'uuid-1',
          deviceName: 'Samsung A14',
        ),
        {
          'login': 'siti.rahma',
          'password': 'rahasia',
          'device_id': 'uuid-1',
          'device_name': 'Samsung A14',
        },
      );
      expect(
        loginToFields(
          login: 'siti.rahma',
          password: 'rahasia',
          deviceId: 'uuid-1',
          deviceName: 'Samsung A14',
          platform: 'android',
          osVersion: '14',
        ),
        containsPair('os_version', '14'),
      );
    });
  });
}
