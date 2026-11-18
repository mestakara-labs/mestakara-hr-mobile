import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/leave/data/leave_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/leave/data/leave_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/leave/domain/leave_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements LeaveRemoteDataSource {}

DioException _http(int status, String message) {
  final options = RequestOptions(path: '/mobile/leave-requests');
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

const _summary = LeaveSummary(
  year: 2026,
  leaveDaysUsed: 5,
  permitDaysUsed: 2,
  pendingDays: 3,
  byType: [
    LeaveTypeTotal(name: 'Cuti Tahunan', days: 5),
    LeaveTypeTotal(name: 'Sakit', days: 2),
    LeaveTypeTotal(name: 'Datang Terlambat', days: 0, hours: 2),
  ],
  permitsThisMonth: 0,
  minNoticeDays: 3,
);

const _sick = LeaveType(
  id: 'lt-2',
  group: 'permit',
  name: 'Sakit',
  attendanceCode: 'S',
  unit: 'day',
  attachmentRule: 'required_over_days',
  attachmentOverDays: 1,
);

void main() {
  late _MockRemote remote;
  late LeaveRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(
      LeaveSubmission(
        leaveType: _sick,
        startDate: DateTime(2026),
        endDate: DateTime(2026),
        reason: '-',
      ),
    );
  });

  setUp(() {
    remote = _MockRemote();
    repo = LeaveRepositoryImpl(remote);
  });

  test('summary berhasil -> Ok', () async {
    when(() => remote.summary()).thenAnswer((_) async => _summary);
    final r = await repo.summary();
    expect(r.valueOrNull?.leaveDaysUsed, 5);
  });

  test('types berhasil -> Ok berisi jenis dari server', () async {
    when(() => remote.types()).thenAnswer((_) async => [_sick]);
    final r = await repo.types();
    expect(r.valueOrNull?.single.name, 'Sakit');
  });

  test('tanpa koneksi -> NetworkFailure', () async {
    when(() => remote.requests()).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/'),
        type: DioExceptionType.connectionError,
      ),
    );
    final r = await repo.requests();
    expect((r as Err).failure, isA<NetworkFailure>());
  });

  test('server menolak -> ServerFailure dengan pesan backend', () async {
    when(() => remote.cancel('L1')).thenThrow(_http(422, 'Sudah diputuskan.'));
    final r = await repo.cancel('L1');
    final failure = (r as Err).failure;
    expect(failure, isA<ServerFailure>());
    expect(failure.message, 'Sudah diputuskan.');
  });

  test('sesi habis -> UnauthorizedFailure', () async {
    when(() => remote.submit(any())).thenThrow(_http(401, 'Unauthenticated'));
    final r = await repo.submit(
      LeaveSubmission(
        leaveType: _sick,
        startDate: DateTime(2026, 11, 17),
        endDate: DateTime(2026, 11, 17),
        reason: 'Demam',
      ),
    );
    expect((r as Err).failure, isA<UnauthorizedFailure>());
  });

  test('data rusak -> UnexpectedFailure', () async {
    when(() => remote.substitutes()).thenThrow(TypeError());
    final r = await repo.substitutes();
    expect((r as Err).failure, isA<UnexpectedFailure>());
  });
}
