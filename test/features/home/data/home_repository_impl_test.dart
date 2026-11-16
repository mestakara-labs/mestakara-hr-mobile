import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/home/data/home_mapper.dart';
import 'package:mestakara_hr_mobile/features/home/data/home_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/home/data/home_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/home/domain/home_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements HomeRemoteDataSource {}

DioException _http(int status, String message) {
  final options = RequestOptions(path: '/mobile/today');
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

final _todayJson = {
  'shift': {
    'shift_name': 'Pagi',
    'start_time': '08:00',
    'end_time': '16:00',
    'checkin_open': '07:30',
    'checkin_close': '08:10',
    'checkout_open': '16:00',
    'checkout_close': '20:00',
  },
  'clock_in': {'time': '2026-11-16T07:52:00', 'label': 'Tepat waktu'},
  'clock_out': null,
  'month_summary': {'present_days': 12, 'late_minutes': 5, 'outside_area': 1},
  'recent_events': [
    {
      'event_type': 'clock_in',
      'occurred_at': '2026-11-16T07:52:00',
      'location_name': 'Kebun Blok A',
      'label': 'Tepat waktu',
    },
  ],
};

void main() {
  late _MockRemote remote;
  late HomeRepositoryImpl repo;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    remote = _MockRemote();
    repo = HomeRepositoryImpl(remote);
  });

  test('today berhasil -> Ok', () async {
    when(() => remote.today()).thenAnswer((_) async => todayInfoFromJson(_todayJson));
    final t = (await repo.today()).valueOrNull!;
    expect(t.shift?.name, 'Pagi');
    expect(t.clockIn?.label, 'Tepat waktu');
    expect(t.clockOut, isNull);
    expect(t.presentDays, 12);
    expect(t.recentEvents.single.isClockIn, isTrue);
    expect(t.fromCache, isFalse);
  });

  test('week meneruskan Senin & Minggu', () async {
    final monday = DateTime(2026, 11, 16);
    final sunday = DateTime(2026, 11, 22);
    when(() => remote.week(monday, sunday)).thenAnswer(
      (_) async => weekDaysFromJson({
        'items': [
          {'date': '2026-11-16', 'shift_name': 'Pagi'},
          {'date': '2026-11-22', 'shift_name': 'Libur', 'is_off': true},
        ],
      }),
    );
    final days = (await repo.week(monday, sunday)).valueOrNull!;
    expect(days.map((d) => d.shiftName), ['Pagi', 'Libur']);
    expect(days.last.isOff, isTrue);
  });

  test('subordinateCounts berhasil -> Ok', () async {
    when(() => remote.subordinateCounts()).thenAnswer(
      (_) async => subordinateCountsFromJson({'all': 10, 'not_clocked_in': 3}),
    );
    final c = (await repo.subordinateCounts()).valueOrNull!;
    expect(c.total, 10);
    expect(c.clockedIn, 7);
  });

  test('tanpa koneksi & tanpa cache -> NetworkFailure', () async {
    when(() => remote.today()).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/'),
        type: DioExceptionType.connectionError,
      ),
    );
    final r = await repo.today();
    expect((r as Err).failure, isA<NetworkFailure>());
  });

  test('server menolak -> ServerFailure dengan pesan backend', () async {
    when(() => remote.subordinateCounts()).thenThrow(_http(403, 'Bukan atasan.'));
    final r = await repo.subordinateCounts();
    final failure = (r as Err).failure;
    expect(failure, isA<ServerFailure>());
    expect(failure.message, 'Bukan atasan.');
  });

  test('data rusak -> UnexpectedFailure', () async {
    // Parsing sungguhan: 'items' wajib ada, jadi mapper melempar.
    when(() => remote.week(any(), any())).thenAnswer((_) async => weekDaysFromJson({}));
    final r = await repo.week(DateTime(2026, 11, 16), DateTime(2026, 11, 22));
    expect(r, isA<Err<List<WeekDay>>>());
    expect((r as Err).failure, isA<UnexpectedFailure>());
  });

  test('mapper: kolom kosong memakai nilai bawaan', () {
    final t = todayInfoFromJson({}, fromCache: true);
    expect(t.shift, isNull);
    expect(t.clockIn, isNull);
    expect(t.presentDays, 0);
    expect(t.lateMinutes, 0);
    expect(t.outsideArea, 0);
    expect(t.recentEvents, isEmpty);
    expect(t.fromCache, isTrue);

    final c = subordinateCountsFromJson({});
    expect(c.total, 0);
    expect(c.notClockedIn, 0);
  });
}
