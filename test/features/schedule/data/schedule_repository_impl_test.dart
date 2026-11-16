import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/schedule/data/schedule_mapper.dart';
import 'package:mestakara_hr_mobile/features/schedule/data/schedule_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/schedule/data/schedule_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/schedule/domain/schedule_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements ScheduleRemoteDataSource {}

DioException _http(int status, String message) {
  final options = RequestOptions(path: '/mobile/schedules');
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

final _range = ScheduleRange(
  workGroupName: 'Regu Petik A',
  locationNames: const ['Blok A'],
  days: [
    ScheduleDay(
      date: DateTime(2026, 11, 17),
      shiftCode: 'P',
      shiftName: 'Pagi',
      isOff: false,
      startTime: '08:00',
      endTime: '16:00',
    ),
  ],
  holidays: const [],
);

void main() {
  late _MockRemote remote;
  late ScheduleRepositoryImpl repo;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    remote = _MockRemote();
    repo = ScheduleRepositoryImpl(remote);
  });

  test('range berhasil -> Ok', () async {
    when(() => remote.range(any(), any())).thenAnswer((_) async => _range);
    final r = await repo.range(DateTime(2026, 11), DateTime(2026, 11, 30));
    expect(r.valueOrNull?.workGroupName, 'Regu Petik A');
  });

  test('day mengambil jadwal tanggal itu saja', () async {
    final date = DateTime(2026, 11, 17);
    when(() => remote.range(date, date)).thenAnswer((_) async => _range);
    final r = await repo.day(date);
    expect(r.valueOrNull?.shiftCode, 'P');
  });

  test('day tanpa jadwal -> Ok(null)', () async {
    final date = DateTime(2026, 11, 18);
    when(() => remote.range(date, date)).thenAnswer((_) async => _range);
    final r = await repo.day(date);
    expect(r, isA<Ok<ScheduleDay?>>());
    expect(r.valueOrNull, isNull);
  });

  test('tanpa koneksi & tanpa cache -> NetworkFailure', () async {
    when(() => remote.range(any(), any())).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/'),
        type: DioExceptionType.connectionError,
      ),
    );
    final r = await repo.range(DateTime(2026, 11), DateTime(2026, 11, 30));
    expect((r as Err).failure, isA<NetworkFailure>());
  });

  test('server menolak -> ServerFailure dengan pesan backend', () async {
    when(() => remote.range(any(), any())).thenThrow(_http(422, 'Rentang tidak valid.'));
    final r = await repo.day(DateTime(2026, 11, 17));
    final failure = (r as Err).failure;
    expect(failure, isA<ServerFailure>());
    expect(failure.message, 'Rentang tidak valid.');
  });

  test('data rusak -> UnexpectedFailure', () async {
    // Parsing sungguhan: 'date' wajib ada, jadi mapper melempar.
    when(() => remote.range(any(), any())).thenAnswer(
      (_) async => scheduleRangeFromJson({
        'items': [
          {'shift_code': 'P'},
        ],
      }),
    );
    final r = await repo.range(DateTime(2026, 11), DateTime(2026, 11, 30));
    expect((r as Err).failure, isA<UnexpectedFailure>());
  });

  test('mapper: kolom kosong memakai nilai bawaan', () {
    final range = scheduleRangeFromJson({
      'items': [
        {'date': '2026-11-17', 'is_off': true},
      ],
    });
    expect(range.workGroupName, '-');
    expect(range.locationNames, isEmpty);
    expect(range.days.single.shiftCode, '-');
    expect(range.days.single.isOff, isTrue);
    expect(range.holidays, isEmpty);
  });
}
