import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/app/providers.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_queue_local_data_source.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_queue_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_queue_repository.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockQueue extends Mock implements AttendanceQueueRepository {}

void main() {
  late _MockQueue queue;
  late ProviderContainer container;

  setUp(() {
    queue = _MockQueue();
    container = ProviderContainer(
      overrides: [attendanceQueueRepositoryProvider.overrideWithValue(queue)],
    );
    when(() => queue.lastUserId()).thenAnswer((_) async => const Ok('u1'));
  });

  tearDown(() => container.dispose());

  test('jumlah belum terkirim untuk logout tidak menghitung yang ditolak (AUTH-11)', () async {
    when(() => queue.all('u1')).thenAnswer(
      (_) async => Ok([
        queued('A'),
        queued('B', status: QueueStatus.sending),
        queued('C', status: QueueStatus.rejected),
      ]),
    );
    expect(await container.read(unsentAttendanceCountProvider)('u1'), 2);
  });

  test('antrean tak terbaca → Failure dilempar (logout tidak diam-diam lolos)', () async {
    when(() => queue.all('u1')).thenAnswer((_) async => const Err(UnexpectedFailure()));
    expect(container.read(unsentAttendanceCountProvider)('u1'), throwsA(isA<UnexpectedFailure>()));
  });

  test('queueProvider dimuat ulang saat antrean berubah', () async {
    when(() => queue.all('u1')).thenAnswer((_) async => Ok([queued('A')]));
    final sub = container.listen(queueProvider, (_, _) {});
    expect((await container.read(queueProvider.future)).length, 1);

    when(() => queue.all('u1')).thenAnswer((_) async => Ok([queued('A'), queued('B')]));
    AttendanceQueueLocalDataSource.changes.value++;
    expect((await container.read(queueProvider.future)).length, 2);
    sub.close();
  });

  test('queueProvider kosong bila belum pernah login', () async {
    when(() => queue.lastUserId()).thenAnswer((_) async => const Ok(null));
    expect(await container.read(queueProvider.future), isEmpty);
    verifyNever(() => queue.all(any()));
  });
}
