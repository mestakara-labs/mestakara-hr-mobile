import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_queue_local_data_source.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';

import '../fake_queue_db.dart';
import '../fixtures.dart';

void main() {
  late FakeQueueDb db;
  late AttendanceQueueLocalDataSource ds;

  setUp(() {
    db = FakeQueueDb();
    ds = AttendanceQueueLocalDataSource(openDb: () async => db);
  });

  test('all: hanya milik pengguna itu, urut dari waktu kejadian', () async {
    await ds.add(queued('B', deviceTime: DateTime(2026, 11, 16, 16)));
    await ds.add(queued('A', deviceTime: DateTime(2026, 11, 16, 7)));
    await ds.add(queued('X', userId: 'lain'));

    final items = await ds.all('u1');
    expect(items.map((e) => e.id), ['A', 'B']);
  });

  test('setStatus mencatat alasan & waktu percobaan; remove menghapus', () async {
    await ds.add(queued('A'));
    await ds.setStatus('A', QueueStatus.rejected, rejectReason: 'Ditolak: periode dikunci');

    final a = (await ds.all('u1')).single;
    expect(a.status, QueueStatus.rejected);
    expect(a.rejectReason, 'Ditolak: periode dikunci');
    expect(a.lastAttemptAt, isNotNull);

    await ds.remove('A');
    expect(await ds.all('u1'), isEmpty);
  });

  test('replace mengganti baris dengan id sama', () async {
    await ds.add(queued('A'));
    await ds.replace(queued('A', isOffline: true));

    final items = await ds.all('u1');
    expect(items, hasLength(1));
    expect(items.single.isOffline, isTrue);
  });

  test('replace gagal → baris lama tetap ada (tidak hilang)', () async {
    await ds.add(queued('A'));
    db.failNextInsert = true;

    await expectLater(ds.replace(queued('A', isOffline: true)), throwsStateError);
    final items = await ds.all('u1');
    expect(items, hasLength(1));
    expect(items.single.isOffline, isFalse);
  });

  test('setiap perubahan memberi tahu layar lewat changes', () async {
    final before = AttendanceQueueLocalDataSource.changes.value;
    await ds.add(queued('A'));
    await ds.setStatus('A', QueueStatus.sending);
    await ds.replace(queued('A'));
    await ds.remove('A');
    expect(AttendanceQueueLocalDataSource.changes.value, before + 4);
  });
}
