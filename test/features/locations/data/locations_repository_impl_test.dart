import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/locations/data/locations_mapper.dart';
import 'package:mestakara_hr_mobile/features/locations/data/locations_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/locations/data/locations_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements LocationsRemoteDataSource {}

void main() {
  late _MockRemote remote;
  late LocationsRepositoryImpl repo;

  setUp(() {
    remote = _MockRemote();
    repo = LocationsRepositoryImpl(remote);
  });

  test('workLocationFromJson membaca angka int maupun double', () {
    final loc = workLocationFromJson({
      'id': 1,
      'name': 'Kebun Blok A',
      'latitude': -6.771,
      'longitude': 107,
      'radius_m': 100,
    });
    expect(loc.longitude, 107.0);
    expect(loc.radiusM, 100.0);
  });

  test('berhasil -> Ok', () async {
    when(() => remote.workLocations()).thenAnswer((_) async => []);
    expect(await repo.workLocations(), isA<Ok>());
  });

  test('tanpa koneksi -> NetworkFailure', () async {
    when(() => remote.workLocations()).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/'),
        type: DioExceptionType.connectionTimeout,
      ),
    );
    final r = await repo.workLocations();
    expect((r as Err).failure, isA<NetworkFailure>());
  });

  test('server menolak -> ServerFailure', () async {
    final options = RequestOptions(path: '/mobile/work-locations');
    when(() => remote.workLocations()).thenThrow(
      DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: options,
          statusCode: 403,
          data: {'message': 'Akun belum punya kelompok kerja.'},
        ),
      ),
    );
    final r = await repo.workLocations();
    expect((r as Err).failure.message, 'Akun belum punya kelompok kerja.');
  });

  test('data rusak -> UnexpectedFailure', () async {
    when(() => remote.workLocations()).thenThrow(TypeError());
    final r = await repo.workLocations();
    expect((r as Err).failure, isA<UnexpectedFailure>());
  });
}
