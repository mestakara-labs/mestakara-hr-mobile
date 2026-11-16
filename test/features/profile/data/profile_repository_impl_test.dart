import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/profile/data/profile_mapper.dart';
import 'package:mestakara_hr_mobile/features/profile/data/profile_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/profile/data/profile_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/profile/domain/profile_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements ProfileRemoteDataSource {}

DioException _http(int status, String message) {
  final options = RequestOptions(path: '/mobile/change-password');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: options,
      statusCode: status,
      data: {'message': message},
    ),
  );
}

void main() {
  late _MockRemote remote;
  late ProfileRepositoryImpl repo;

  setUp(() {
    remote = _MockRemote();
    repo = ProfileRepositoryImpl(remote);
  });

  test('personalData berhasil -> Ok', () async {
    when(
      () => remote.personalData(),
    ).thenAnswer((_) async => const PersonalData(fullName: 'Siti Rahmawati'));
    final r = await repo.personalData();
    expect(r.valueOrNull?.fullName, 'Siti Rahmawati');
  });

  test('tanpa koneksi -> NetworkFailure', () async {
    when(() => remote.personalData()).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/'),
        type: DioExceptionType.connectionError,
      ),
    );
    final r = await repo.personalData();
    expect((r as Err).failure, isA<NetworkFailure>());
  });

  test('server menolak -> ServerFailure dengan pesan backend', () async {
    when(
      () => remote.changePassword(
        currentPassword: any(named: 'currentPassword'),
        newPassword: any(named: 'newPassword'),
      ),
    ).thenThrow(_http(422, 'Kata sandi saat ini salah.'));
    final r = await repo.changePassword(
      currentPassword: 'salah',
      newPassword: 'baru12345',
    );
    final failure = (r as Err).failure;
    expect(failure, isA<ServerFailure>());
    expect(failure.message, 'Kata sandi saat ini salah.');
  });

  test('data rusak -> UnexpectedFailure', () async {
    when(() => remote.personalData()).thenThrow(TypeError());
    final r = await repo.personalData();
    expect((r as Err).failure, isA<UnexpectedFailure>());
  });

  group('mapper', () {
    test('angka dibaca sebagai teks, null tetap null', () {
      final p = personalDataFromJson({
        'full_name': 'Siti',
        'nik': 3203001,
        'whatsapp': null,
        'birth_date': '1990-01-12',
        'educations': [
          {'level': 'SMA', 'major': null, 'graduation_year': 2008},
        ],
        'family': [
          {'name': 'Rizky', 'relation': 'Anak', 'birth_date': '2015-07-02'},
        ],
      });
      expect(p.nik, '3203001');
      expect(p.whatsapp, isNull);
      expect(p.birthDate, DateTime(1990, 1, 12));
      expect(p.educations.single.graduationYear, '2008');
      expect(p.educations.single.major, isNull);
      expect(p.family.single.birthDate, DateTime(2015, 7, 2));
      expect(p.bankAccounts, isEmpty);
    });

    test('body ganti kata sandi menyertakan konfirmasi', () {
      expect(
        passwordChangeToFields(currentPassword: 'a', newPassword: 'b'),
        {
          'current_password': 'a',
          'new_password': 'b',
          'new_password_confirmation': 'b',
        },
      );
    });
  });
}
