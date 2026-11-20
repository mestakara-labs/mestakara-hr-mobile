import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/formatters.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockRemote extends Mock implements AttendanceRemoteDataSource {}

class _MockDio extends Mock implements Dio {}

DioException _networkError() => DioException(
  requestOptions: RequestOptions(path: '/'),
  type: DioExceptionType.connectionError,
);

DioException _serverError(int status, String message) {
  final options = RequestOptions(path: '/mobile/attendance-events');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status, data: {'message': message}),
  );
}

void main() {
  late _MockRemote remote;
  late AttendanceRepositoryImpl repo;

  setUpAll(() => registerFallbackValue(<QueuedEvent>[]));

  setUp(() {
    remote = _MockRemote();
    repo = AttendanceRepositoryImpl(remote);
  });

  group('todayShift', () {
    test('berhasil → Ok (null = libur)', () async {
      when(() => remote.todayShift()).thenAnswer((_) async => shiftPagi);
      expect((await repo.todayShift()).valueOrNull?.name, 'Pagi');

      when(() => remote.todayShift()).thenAnswer((_) async => null);
      final result = await repo.todayShift();
      expect(result, isA<Ok<ShiftInfo?>>());
      expect(result.valueOrNull, isNull);
    });

    test('tidak ada sinyal & tanpa cache → NetworkFailure', () async {
      when(() => remote.todayShift()).thenThrow(_networkError());
      final result = await repo.todayShift();
      expect((result as Err).failure, isA<NetworkFailure>());
    });
  });

  group('history', () {
    test('server error → ServerFailure berisi pesan server', () async {
      when(() => remote.history(any())).thenThrow(_serverError(500, 'Server sibuk'));
      final failure = (await repo.history('2026-11') as Err).failure;
      expect(failure, isA<ServerFailure>());
      expect(failure.message, 'Server sibuk');
    });

    test('data rusak → UnexpectedFailure', () async {
      when(() => remote.historyDetail(any())).thenThrow(const FormatException('rusak'));
      final failure = (await repo.historyDetail('2026-11-02') as Err).failure;
      expect(failure, isA<UnexpectedFailure>());
    });
  });

  group('sendEvents', () {
    test('berhasil → jawaban per absen', () async {
      when(() => remote.sendEvents(any(), any())).thenAnswer(
        (_) async => [const SyncResult(id: 'A', accepted: true)],
      );
      final result = await repo.sendEvents(queueKindSelf, [queued('A')]);
      expect(result.valueOrNull!.single.id, 'A');
    });

    test('tidak ada sinyal → NetworkFailure', () async {
      when(() => remote.sendEvents(any(), any())).thenThrow(_networkError());
      final result = await repo.sendEvents(queueKindSelf, [queued('A')]);
      expect((result as Err).failure, isA<NetworkFailure>());
    });
  });

  group('AttendanceRemoteDataSource.sendEvents', () {
    late _MockDio dio;

    setUp(() => dio = _MockDio());

    void answer(List<Map<String, dynamic>> data) => when(
      () => dio.post(any(), data: any(named: 'data')),
    ).thenAnswer(
      (i) async => Response(
        requestOptions: RequestOptions(path: i.positionalArguments.first as String),
        data: {'data': data},
      ),
    );

    test('absen sendiri ke /mobile/attendance-events, device_time dengan offset', () async {
      answer([
        {'id': 'A', 'status': 'accepted'},
      ]);
      final results = await AttendanceRemoteDataSource(dio).sendEvents(queueKindSelf, [queued('A')]);

      final captured = verify(() => dio.post(captureAny(), data: captureAny(named: 'data'))).captured;
      expect(captured[0], '/mobile/attendance-events');
      expect(captured[1], {
        'events': [
          {
            'id': 'A',
            'is_offline': false,
            // Ditulis ulang dari QueuedEvent.deviceTime, selalu dengan offset.
            'device_time': Fmt.apiDateTime(queued('A').deviceTime),
          },
        ],
      });
      expect(results.single.accepted, isTrue);
    });

    test('absen bawahan ke /mobile/subordinate-attendance-events', () async {
      answer([]);
      await AttendanceRemoteDataSource(dio).sendEvents(queueKindProxy, [queued('P', kind: 'proxy')]);
      verify(() => dio.post('/mobile/subordinate-attendance-events', data: any(named: 'data')));
    });
  });
}
