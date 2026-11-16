import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/overtime/data/overtime_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/overtime/data/overtime_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/overtime/domain/overtime_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements OvertimeRemoteDataSource {}

DioException _http(int status, String message) {
  final options = RequestOptions(path: '/mobile/overtimes');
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

const _month = OvertimeMonth(
  totalHours: 6,
  count: 3,
  maxHoursPerDay: 4,
  maxHoursPerWeek: 18,
  estimatedPay: 0,
  rulesNote: '',
  items: [],
);

final _submission = OvertimeSubmission(
  date: DateTime(2026, 11, 16),
  startTime: '16:00',
  endTime: '18:00',
  description: 'Rekap absensi',
);

void main() {
  late _MockRemote remote;
  late OvertimeRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(_submission);
  });

  setUp(() {
    remote = _MockRemote();
    repo = OvertimeRepositoryImpl(remote);
  });

  test('rekap bulan berhasil -> Ok', () async {
    when(() => remote.month(any())).thenAnswer((_) async => _month);
    final r = await repo.month(DateTime(2026, 11));
    expect(r.valueOrNull?.count, 3);
  });

  test('catat lembur berhasil -> Ok', () async {
    when(() => remote.create(any())).thenAnswer((_) async {});
    final r = await repo.create(_submission);
    expect(r, isA<Ok<void>>());
  });

  test('tanpa koneksi -> NetworkFailure', () async {
    when(() => remote.month(any())).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/'),
        type: DioExceptionType.connectionError,
      ),
    );
    final r = await repo.month(DateTime(2026, 11));
    expect((r as Err).failure, isA<NetworkFailure>());
  });

  test('server menolak -> ServerFailure dengan pesan backend', () async {
    when(() => remote.create(any()))
        .thenThrow(_http(422, 'Melebihi batas lembur per hari.'));
    final r = await repo.create(_submission);
    final failure = (r as Err).failure;
    expect(failure, isA<ServerFailure>());
    expect(failure.message, 'Melebihi batas lembur per hari.');
  });

  test('data rusak -> UnexpectedFailure', () async {
    when(() => remote.month(any())).thenThrow(TypeError());
    final r = await repo.month(DateTime(2026, 11));
    expect((r as Err).failure, isA<UnexpectedFailure>());
  });
}
