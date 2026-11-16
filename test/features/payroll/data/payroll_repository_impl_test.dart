import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/payroll/data/payroll_mapper.dart';
import 'package:mestakara_hr_mobile/features/payroll/data/payroll_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/payroll/data/payroll_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/payroll/domain/payroll_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements PayrollRemoteDataSource {}

DioException _http(int status, String message) {
  final options = RequestOptions(path: '/mobile/payslips');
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
  late PayrollRepositoryImpl repo;

  setUp(() {
    remote = _MockRemote();
    repo = PayrollRepositoryImpl(remote);
  });

  test('list berhasil -> Ok', () async {
    when(() => remote.list()).thenAnswer(
      (_) async => const PayslipList(items: [], draftNote: 'Draf'),
    );
    final r = await repo.list();
    expect(r.valueOrNull?.draftNote, 'Draf');
    expect(r.valueOrNull?.latest, isNull);
  });

  test('tanpa koneksi -> NetworkFailure', () async {
    when(() => remote.list()).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/'),
        type: DioExceptionType.connectionError,
      ),
    );
    final r = await repo.list();
    expect((r as Err).failure, isA<NetworkFailure>());
  });

  test('server menolak -> ServerFailure dengan pesan backend', () async {
    when(
      () => remote.detail('2026-10'),
    ).thenThrow(_http(404, 'Slip belum dikunci.'));
    final r = await repo.detail('2026-10');
    final failure = (r as Err).failure;
    expect(failure, isA<ServerFailure>());
    expect(failure.message, 'Slip belum dikunci.');
  });

  test('data rusak -> UnexpectedFailure', () async {
    when(() => remote.detail(any())).thenThrow(TypeError());
    final r = await repo.detail('2026-10');
    expect((r as Err).failure, isA<UnexpectedFailure>());
  });

  test('mapper membaca kolom slip seperti sebelumnya', () {
    final slip = payslipFromJson({
      'period': '2026-10',
      'period_label': 'Oktober 2026',
      'status': 'locked',
      'hke': 22,
      'present_days': 21,
      'earnings': [
        {'label': 'Premi hadir penuh', 'amount': 500000},
      ],
      'net_pay': 4200000,
      'bank': {'name': 'Bank Mandiri', 'account_masked': '•••• 4821'},
    });
    expect(slip.isLocked, isTrue);
    expect(slip.earnings.single.amount, 500000);
    expect(slip.deductions, isEmpty);
    expect(slip.bankName, 'Bank Mandiri');
    expect(slip.bankHolder, '');
    expect(slip.employeeName, isNull);
  });
}
