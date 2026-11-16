import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/notifications/data/notifications_mapper.dart';
import 'package:mestakara_hr_mobile/features/notifications/data/notifications_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/notifications/data/notifications_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/notifications/domain/notifications_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements NotificationsRemoteDataSource {}

DioException _http(int status, String message) {
  final options = RequestOptions(path: '/mobile/notifications');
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
  late NotificationsRepositoryImpl repo;

  setUp(() {
    remote = _MockRemote();
    repo = NotificationsRepositoryImpl(remote);
  });

  test('list berhasil -> Ok', () async {
    when(() => remote.list()).thenAnswer(
      (_) async => [
        AppNotification(
          id: 'N1',
          type: 'sync_success',
          title: 'Absen terkirim',
          body: '-',
          createdAt: DateTime(2026, 11, 16),
          isRead: false,
        ),
      ],
    );
    final r = await repo.list();
    expect(r.valueOrNull?.single.id, 'N1');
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
    when(() => remote.list()).thenThrow(_http(403, 'Tidak diizinkan.'));
    final r = await repo.list();
    final failure = (r as Err).failure;
    expect(failure, isA<ServerFailure>());
    expect(failure.message, 'Tidak diizinkan.');
  });

  test('data rusak -> UnexpectedFailure', () async {
    when(() => remote.list()).thenThrow(TypeError());
    final r = await repo.list();
    expect((r as Err).failure, isA<UnexpectedFailure>());
  });

  test('mapper: kolom kosong memakai nilai bawaan', () {
    final n = appNotificationFromJson({'id': 7, 'is_read': 'ya'});
    expect(n.id, '7');
    expect(n.type, '');
    expect(n.title, '');
    expect(n.isRead, isFalse);
  });
}
