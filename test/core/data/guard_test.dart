import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/data/guard.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';

DioException _dioError({int? status, Object? body, DioExceptionType? type}) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: type ?? DioExceptionType.badResponse,
    response: status == null
        ? null
        : Response(requestOptions: options, statusCode: status, data: body),
  );
}

Failure _failureOf(Result<Object?> r) => (r as Err).failure;

void main() {
  test('berhasil -> Ok berisi nilai', () async {
    final r = await guard(() async => 42);
    expect(r, isA<Ok<int>>());
    expect(r.valueOrNull, 42);
  });

  test('tanpa koneksi -> NetworkFailure', () async {
    final r = await guard<void>(
      () => throw _dioError(type: DioExceptionType.connectionError),
    );
    expect(_failureOf(r), isA<NetworkFailure>());
  });

  test('401 -> UnauthorizedFailure', () async {
    final r = await guard<void>(
      () => throw _dioError(status: 401, body: {'message': 'Unauthenticated'}),
    );
    expect(_failureOf(r), isA<UnauthorizedFailure>());
  });

  test('422 -> ServerFailure dengan pesan & kode backend', () async {
    final r = await guard<void>(
      () => throw _dioError(
        status: 422,
        body: {'message': 'Kuota cuti habis.', 'code': 'quota_exceeded'},
      ),
    );
    final f = _failureOf(r) as ServerFailure;
    expect(f.message, 'Kuota cuti habis.');
    expect(f.code, 'quota_exceeded');
    expect(f.statusCode, 422);
  });

  test('error parsing -> UnexpectedFailure', () async {
    final r = await guard<int>(() async => int.parse('bukan angka'));
    expect(_failureOf(r), isA<UnexpectedFailure>());
  });

  test('Failure yang dilempar diteruskan apa adanya', () async {
    final r = await guard<void>(() => throw const NetworkFailure('x'));
    expect(_failureOf(r).message, 'x');
  });

  test('valueOrThrow melempar Failure', () {
    const Result<int> r = Err(UnexpectedFailure());
    expect(() => r.valueOrThrow, throwsA(isA<UnexpectedFailure>()));
  });
}
