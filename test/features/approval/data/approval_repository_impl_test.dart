import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/approval/data/approval_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/approval/data/approval_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/approval/domain/approval_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements ApprovalRemoteDataSource {}

DioException _http(int status, String message) {
  final options = RequestOptions(path: '/mobile/approvals/A1/decision');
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

const _list = ApprovalList(
  summary: ApprovalSummary(
    pending: 2,
    pendingLeave: 1,
    pendingPermit: 1,
    approvedThisMonth: 0,
    rejectedThisMonth: 0,
    teamOnLeaveToday: 0,
  ),
  items: [],
);

void main() {
  late _MockRemote remote;
  late ApprovalRepositoryImpl repo;

  setUp(() {
    remote = _MockRemote();
    repo = ApprovalRepositoryImpl(remote);
  });

  test('list berhasil -> Ok', () async {
    when(() => remote.list('pending')).thenAnswer((_) async => _list);
    final r = await repo.list('pending');
    expect(r.valueOrNull?.summary.pending, 2);
  });

  test('approve mengirim keputusan approve beserta catatan', () async {
    when(
      () => remote.decide(
        'A1',
        decision: any(named: 'decision'),
        reason: any(named: 'reason'),
        note: any(named: 'note'),
      ),
    ).thenAnswer((_) async {});

    final r = await repo.approve('A1', note: 'Oke');

    expect(r, isA<Ok<void>>());
    verify(() => remote.decide('A1', decision: 'approve', note: 'Oke'))
        .called(1);
  });

  test('reject mengirim keputusan reject beserta alasan', () async {
    when(
      () => remote.decide(
        'A1',
        decision: any(named: 'decision'),
        reason: any(named: 'reason'),
        note: any(named: 'note'),
      ),
    ).thenAnswer((_) async {});

    await repo.reject('A1', reason: 'Dokumen kurang', note: '');

    verify(
      () => remote.decide(
        'A1',
        decision: 'reject',
        reason: 'Dokumen kurang',
        note: '',
      ),
    ).called(1);
  });

  test('tanpa koneksi -> NetworkFailure', () async {
    when(() => remote.detail('A1')).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/'),
        type: DioExceptionType.connectionError,
      ),
    );
    final r = await repo.detail('A1');
    expect((r as Err).failure, isA<NetworkFailure>());
  });

  test(
    'sudah diputuskan (422) -> ServerFailure dengan pesan backend',
    () async {
      when(
        () => remote.decide(
          'A1',
          decision: any(named: 'decision'),
          reason: any(named: 'reason'),
          note: any(named: 'note'),
        ),
      ).thenThrow(_http(422, 'Pengajuan sudah diputuskan.'));

      final r = await repo.approve('A1');

      final failure = (r as Err).failure;
      expect(failure, isA<ServerFailure>());
      expect((failure as ServerFailure).statusCode, 422);
      expect(failure.message, 'Pengajuan sudah diputuskan.');
    },
  );

  test('data rusak -> UnexpectedFailure', () async {
    when(() => remote.list('all')).thenThrow(TypeError());
    final r = await repo.list('all');
    expect((r as Err).failure, isA<UnexpectedFailure>());
  });
}
