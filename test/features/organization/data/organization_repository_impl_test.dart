import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/organization/data/organization_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/organization/data/organization_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/organization/domain/organization_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements OrganizationRemoteDataSource {}

DioException _http(int status, String message) {
  final options = RequestOptions(path: '/mobile/work-group');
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

const _history = AssignmentHistory(
  serviceLength: '2 th 10 bln',
  employmentStatus: 'Karyawan Tetap',
  items: [],
);

void main() {
  late _MockRemote remote;
  late OrganizationRepositoryImpl repo;

  setUp(() {
    remote = _MockRemote();
    repo = OrganizationRepositoryImpl(remote);
  });

  test('riwayat jabatan berhasil -> Ok', () async {
    when(() => remote.assignmentHistory()).thenAnswer((_) async => _history);
    final r = await repo.assignmentHistory();
    expect(r.valueOrNull?.serviceLength, '2 th 10 bln');
  });

  test('tanpa koneksi & tanpa cache -> NetworkFailure', () async {
    when(() => remote.workGroup()).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/'),
        type: DioExceptionType.connectionError,
      ),
    );
    final r = await repo.workGroup();
    expect((r as Err).failure, isA<NetworkFailure>());
  });

  test('server menolak -> ServerFailure dengan pesan backend', () async {
    when(() => remote.workGroup())
        .thenThrow(_http(404, 'Belum tergabung dalam kelompok kerja.'));
    final r = await repo.workGroup();
    final failure = (r as Err).failure;
    expect(failure, isA<ServerFailure>());
    expect(failure.message, 'Belum tergabung dalam kelompok kerja.');
  });

  test('data rusak -> UnexpectedFailure', () async {
    when(() => remote.assignmentHistory()).thenThrow(TypeError());
    final r = await repo.assignmentHistory();
    expect((r as Err).failure, isA<UnexpectedFailure>());
  });
}
