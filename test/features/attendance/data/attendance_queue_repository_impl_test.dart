import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_queue_local_data_source.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_queue_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';

import '../fake_queue_db.dart';
import '../fixtures.dart';

ClockEvent _clock({bool isOffline = false}) => ClockEvent(
  id: 'E1',
  userId: 'u1',
  type: ClockEventType.clockIn,
  deviceTime: DateTime(2026, 11, 16, 7, 45),
  latitude: -6.77,
  longitude: 107.61,
  accuracyM: 7.5,
  isOffline: isOffline,
  integrity: integrityJson,
  locationLabel: 'Kebun Blok A · dalam area',
);

void main() {
  late FakeQueueDb db;
  late AttendanceQueueRepositoryImpl repo;

  setUpAll(() => initializeDateFormatting('id_ID'));

  setUp(() {
    db = FakeQueueDb();
    repo = AttendanceQueueRepositoryImpl(
      AttendanceQueueLocalDataSource(openDb: () async => db),
      deviceId: () async => 'DEV-1',
    );
  });

  test('addClock menyimpan payload lengkap dengan device_id', () async {
    expect(await repo.addClock(_clock()), isA<Ok<void>>());

    final saved = (await repo.all('u1')).valueOrNull!.single;
    expect(saved.kind, queueKindSelf);
    expect(saved.payload['device_id'], 'DEV-1');
    expect(saved.payload['is_offline'], isFalse);
  });

  test('replaceClock menandai offline tanpa mengubah id & jam HP', () async {
    await repo.addClock(_clock());
    await repo.replaceClock(_clock().asOffline());

    final saved = (await repo.all('u1')).valueOrNull!.single;
    expect(saved.id, 'E1');
    expect(saved.isOffline, isTrue);
    expect(saved.deviceTime, DateTime(2026, 11, 16, 7, 45));
  });

  test('database gagal → UnexpectedFailure, bukan exception', () async {
    db.failNextInsert = true;
    final result = await repo.addClock(_clock());
    expect((result as Err).failure, isA<UnexpectedFailure>());
  });

  test('id ganda ditolak database → Err (absen lama tidak tertimpa)', () async {
    await repo.add(queued('A'));
    final result = await repo.add(queued('A', isOffline: true));
    expect(result, isA<Err<void>>());
    expect((await repo.all('u1')).valueOrNull!.single.isOffline, isFalse);
  });
}
