import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/data/proxy_attendance_mapper.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/data/proxy_attendance_queue_data_source.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/data/proxy_attendance_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/data/proxy_attendance_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/domain/proxy_attendance_entities.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockRemote extends Mock implements ProxyAttendanceRemoteDataSource {}

class _MockQueue extends Mock implements ProxyAttendanceQueueDataSource {}

const _page = SubordinatePage(items: [], currentPage: 1, lastPage: 1, counts: {});

RecordedEvent _event(String id, int hour, RecordedStatus status) => RecordedEvent(
  id: id,
  employeeName: 'Andi Saputra',
  eventType: ProxyEventType.clockIn,
  time: DateTime(2026, 11, 16, hour),
  isOffline: false,
  status: status,
);

DioException _networkError() => DioException(
  requestOptions: RequestOptions(path: '/'),
  type: DioExceptionType.connectionTimeout,
);

DioException _serverError(String message) {
  final options = RequestOptions(path: '/mobile/subordinates');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: 422, data: {'message': message}),
  );
}

void main() {
  late _MockRemote remote;
  late _MockQueue queue;
  late ProxyAttendanceRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(SubordinateFilter.all);
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(<ProxyEntry>[]);
  });

  setUp(() {
    remote = _MockRemote();
    queue = _MockQueue();
    repo = ProxyAttendanceRepositoryImpl(remote, queue);
  });

  void stubSubordinates(Future<SubordinatePage> Function() answer) => when(
    () => remote.subordinates(
      filter: any(named: 'filter'),
      search: any(named: 'search'),
      page: any(named: 'page'),
    ),
  ).thenAnswer((_) => answer());

  group('subordinates', () {
    test('berhasil -> Ok, parameter diteruskan', () async {
      stubSubordinates(() async => _page);
      final r = await repo.subordinates(filter: SubordinateFilter.notClockedOut, search: 'andi', page: 2);
      expect(r, isA<Ok<SubordinatePage>>());
      verify(
        () => remote.subordinates(filter: SubordinateFilter.notClockedOut, search: 'andi', page: 2),
      ).called(1);
    });

    test('tanpa koneksi -> NetworkFailure', () async {
      stubSubordinates(() async => throw _networkError());
      final r = await repo.subordinates(filter: SubordinateFilter.all);
      expect((r as Err).failure, isA<NetworkFailure>());
    });

    test('server menolak -> ServerFailure dengan pesan backend', () async {
      stubSubordinates(() async => throw _serverError('Anda tidak punya bawahan Casual.'));
      final r = await repo.subordinates(filter: SubordinateFilter.all);
      final failure = (r as Err).failure;
      expect(failure, isA<ServerFailure>());
      expect(failure.message, 'Anda tidak punya bawahan Casual.');
    });

    test('data rusak -> UnexpectedFailure', () async {
      stubSubordinates(() async => throw TypeError());
      final r = await repo.subordinates(filter: SubordinateFilter.all);
      expect((r as Err).failure, isA<UnexpectedFailure>());
    });
  });

  group('recorded', () {
    test('gabungan server + antrean HP, terbaru di atas', () async {
      when(() => remote.recorded(any())).thenAnswer(
        (_) async => [_event('S1', 7, RecordedStatus.accepted), _event('S2', 9, RecordedStatus.accepted)],
      );
      when(() => queue.recorded(any())).thenAnswer(
        (_) async => [_event('Q1', 8, RecordedStatus.pending)],
      );

      final r = await repo.recorded(DateTime(2026, 11, 16));
      expect((r as Ok<List<RecordedEvent>>).value.map((e) => e.id), ['S2', 'Q1', 'S1']);
    });

    test('server gagal (offline) -> isi antrean saja, tetap Ok', () async {
      when(() => remote.recorded(any())).thenThrow(_networkError());
      when(() => queue.recorded(any())).thenAnswer(
        (_) async => [_event('Q1', 8, RecordedStatus.rejected)],
      );

      final r = await repo.recorded(DateTime(2026, 11, 16));
      expect((r as Ok<List<RecordedEvent>>).value.map((e) => e.id), ['Q1']);
    });

    test('antrean HP gagal dibaca -> UnexpectedFailure', () async {
      when(() => remote.recorded(any())).thenAnswer((_) async => []);
      when(() => queue.recorded(any())).thenThrow(StateError('db'));

      final r = await repo.recorded(DateTime(2026, 11, 16));
      expect((r as Err).failure, isA<UnexpectedFailure>());
    });
  });

  group('submit', () {
    test('berhasil -> hasil per id dari antrean', () async {
      when(() => queue.enqueueAndSync(any())).thenAnswer(
        (_) async => {'id-1': const ProxySendResult(accepted: true)},
      );
      final r = await repo.submit([]);
      expect((r as Ok<Map<String, ProxySendResult>>).value['id-1']!.accepted, isTrue);
    });

    test('gagal menyimpan ke antrean -> UnexpectedFailure', () async {
      when(() => queue.enqueueAndSync(any())).thenThrow(StateError('db'));
      final r = await repo.submit([]);
      expect((r as Err).failure, isA<UnexpectedFailure>());
    });
  });

  group('mapper', () {
    test('subordinatePageFromJson: halaman, jumlah per filter, absen hari ini', () {
      final page = subordinatePageFromJson({
        'data': [
          {
            'id': 7,
            'name': 'Andi Saputra',
            'nik': '3201',
            'position_name': 'Pemetik',
            'group_name': 'Regu Petik A',
            'clock_in': {'time': '2026-11-16T07:40:00+07:00', 'by_name': 'Budi S.'},
            'clock_out': null,
          },
        ],
        'meta': {
          'current_page': 1,
          'last_page': 3,
          'counts': {'not_clocked_in': 8, 'not_clocked_out': 16, 'all': 24},
        },
      });

      expect(page.hasMore, isTrue);
      expect(page.counts, {
        SubordinateFilter.notClockedIn: 8,
        SubordinateFilter.notClockedOut: 16,
        SubordinateFilter.all: 24,
      });
      final s = page.items.single;
      expect(s.id, '7');
      expect(s.clockIn!.byName, 'Budi S.');
      expect(s.clockOut, isNull);
    });

    test('proxyEntryToPayload: kolom POST /mobile/subordinate-attendance-events', () {
      final entry = ProxyEntry(
        id: 'id-1',
        recordedById: 'U1',
        subordinate: subordinate('7', 'Andi Saputra'),
        eventType: ProxyEventType.clockOut,
        time: DateTime.utc(2026, 11, 16, 9),
        latitude: -6.77,
        longitude: 107.61,
        accuracyM: 12.5,
        integrity: const {'rooted': false},
      );
      final payload = proxyEntryToPayload(entry, deviceId: 'dev-1', isOffline: true);
      expect(payload, {
        'id': 'id-1',
        'employee_id': '7',
        'employee_name': 'Andi Saputra',
        'event_type': 'clock_out',
        'device_time': '2026-11-16T09:00:00.000Z',
        'latitude': -6.77,
        'longitude': 107.61,
        'accuracy_m': 12.5,
        'device_id': 'dev-1',
        'is_offline': true,
        'integrity': {'rooted': false},
      });
    });
  });
}
