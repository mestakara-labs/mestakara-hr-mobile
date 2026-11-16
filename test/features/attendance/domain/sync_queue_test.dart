import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_queue_repository.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_repository.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/usecases/sync_queue.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockQueue extends Mock implements AttendanceQueueRepository {}

class _MockRemote extends Mock implements AttendanceRepository {}

void main() {
  late _MockQueue queue;
  late _MockRemote remote;
  late SyncQueue sync;

  setUpAll(() {
    registerFallbackValue(QueueStatus.pending);
    registerFallbackValue(<QueuedEvent>[]);
  });

  setUp(() {
    queue = _MockQueue();
    remote = _MockRemote();
    sync = SyncQueue(queue, remote);
    when(() => queue.lastUserId()).thenAnswer((_) async => const Ok('u1'));
    when(() => queue.hasSession()).thenAnswer((_) async => const Ok(true));
    when(() => queue.setStatus(any(), any(), rejectReason: any(named: 'rejectReason')))
        .thenAnswer((_) async => const Ok(null));
    when(() => queue.remove(any())).thenAnswer((_) async => const Ok(null));
  });

  void queueHas(List<QueuedEvent> items) =>
      when(() => queue.all('u1')).thenAnswer((_) async => Ok(items));

  void serverAnswers(String kind, Result<List<SyncResult>> result) =>
      when(() => remote.sendEvents(kind, any())).thenAnswer((_) async => result);

  test('tanpa sesi (refresh token) → tidak mengirim apa pun (SYNC-08)', () async {
    when(() => queue.hasSession()).thenAnswer((_) async => const Ok(false));
    expect(await sync(), isEmpty);
    verifyNever(() => queue.all(any()));
    verifyNever(() => remote.sendEvents(any(), any()));
  });

  test('belum pernah login → tidak mengirim', () async {
    when(() => queue.lastUserId()).thenAnswer((_) async => const Ok(null));
    expect(await sync(), isEmpty);
    verifyNever(() => remote.sendEvents(any(), any()));
  });

  test('diterima → dihapus dari antrean; ditolak → disimpan beserta alasannya', () async {
    queueHas([queued('A'), queued('B')]);
    serverAnswers(
      queueKindSelf,
      const Ok([
        SyncResult(id: 'A', accepted: true, attendanceLabel: 'Tepat waktu'),
        SyncResult(id: 'B', accepted: false, message: 'Ditolak: periode dikunci'),
      ]),
    );

    final results = await sync();

    expect(results.keys, ['A', 'B']);
    verify(() => queue.setStatus('A', QueueStatus.sending)).called(1);
    verify(() => queue.setStatus('B', QueueStatus.sending)).called(1);
    verify(() => queue.remove('A')).called(1);
    verifyNever(() => queue.remove('B'));
    verify(() => queue.setStatus('B', QueueStatus.rejected, rejectReason: 'Ditolak: periode dikunci'))
        .called(1);
  });

  test('tidak ada sinyal → tidak ada yang dihapus, semua kembali menunggu', () async {
    queueHas([queued('A'), queued('B')]);
    serverAnswers(queueKindSelf, const Err(NetworkFailure()));

    expect(await sync(), isEmpty);
    verifyNever(() => queue.remove(any()));
    verify(() => queue.setStatus('A', QueueStatus.pending)).called(1);
    verify(() => queue.setStatus('B', QueueStatus.pending)).called(1);
  });

  test('server error (5xx) juga tidak menghapus apa pun', () async {
    queueHas([queued('A')]);
    serverAnswers(queueKindSelf, const Err(ServerFailure('Server sibuk', statusCode: 500)));

    expect(await sync(), isEmpty);
    verifyNever(() => queue.remove(any()));
    verify(() => queue.setStatus('A', QueueStatus.pending)).called(1);
  });

  test('yang ditolak tidak dikirim ulang', () async {
    queueHas([queued('R', status: QueueStatus.rejected), queued('A')]);
    serverAnswers(queueKindSelf, const Ok([]));

    await sync();

    final sent = verify(() => remote.sendEvents(queueKindSelf, captureAny())).captured.single
        as List<QueuedEvent>;
    expect(sent.map((e) => e.id), ['A']);
    verifyNever(() => queue.setStatus('R', any()));
  });

  test('absen sendiri & absen bawahan dikirim terpisah sesuai jenisnya', () async {
    queueHas([queued('S'), queued('P', kind: queueKindProxy)]);
    serverAnswers(queueKindSelf, const Ok([SyncResult(id: 'S', accepted: true)]));
    serverAnswers(queueKindProxy, const Ok([SyncResult(id: 'P', accepted: true)]));

    final results = await sync();

    expect(results.keys, unorderedEquals(['S', 'P']));
    final self = verify(() => remote.sendEvents(queueKindSelf, captureAny())).captured.single
        as List<QueuedEvent>;
    final proxy = verify(() => remote.sendEvents(queueKindProxy, captureAny())).captured.single
        as List<QueuedEvent>;
    expect(self.map((e) => e.id), ['S']);
    expect(proxy.map((e) => e.id), ['P']);
  });

  test('antrean gagal diperbarui setelah diterima → semua kembali menunggu', () async {
    queueHas([queued('A'), queued('B')]);
    serverAnswers(
      queueKindSelf,
      const Ok([SyncResult(id: 'A', accepted: true), SyncResult(id: 'B', accepted: true)]),
    );
    when(() => queue.remove('A')).thenAnswer((_) async => const Err(UnexpectedFailure()));

    final results = await sync();

    expect(results, isEmpty);
    verifyNever(() => queue.remove('B'));
    verify(() => queue.setStatus('A', QueueStatus.pending)).called(1);
    verify(() => queue.setStatus('B', QueueStatus.pending)).called(1);
  });

  test('dipanggil saat masih berjalan → panggilan kedua tidak mengirim', () async {
    queueHas([queued('A')]);
    final gate = Completer<Result<List<SyncResult>>>();
    when(() => remote.sendEvents(queueKindSelf, any())).thenAnswer((_) => gate.future);

    final first = sync();
    await Future<void>.delayed(Duration.zero);
    expect(await SyncQueue(queue, remote)(), isEmpty);

    gate.complete(const Ok([SyncResult(id: 'A', accepted: true)]));
    expect((await first).keys, ['A']);
    verify(() => remote.sendEvents(queueKindSelf, any())).called(1);

    // Setelah selesai boleh dipanggil lagi.
    queueHas([]);
    expect(await sync(), isEmpty);
  });

  test('antrean tidak terbaca → tidak melempar, tidak mengirim', () async {
    when(() => queue.all('u1')).thenAnswer((_) async => const Err(UnexpectedFailure()));
    expect(await sync(), isEmpty);
    verifyNever(() => remote.sendEvents(any(), any()));
  });
}
