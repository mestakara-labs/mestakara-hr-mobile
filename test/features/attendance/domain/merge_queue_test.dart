import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/usecases/merge_queue.dart';

import '../fixtures.dart';

void main() {
  final month = DateTime(2026, 11);
  final day2 = HistoryDay(
    date: DateTime(2026, 11, 2),
    code: 'K',
    codeLabel: 'Kerja',
    flags: const [],
    clockIn: DateTime(2026, 11, 2, 7, 50),
  );

  test('hari baru dari antrean → Menunggu, bertanda offline, urut terbaru di atas', () {
    final result = mergeQueue(
      [day2],
      [queued('A', deviceTime: DateTime(2026, 11, 16, 7, 45), isOffline: true)],
      month,
    );

    expect(result.map((d) => d.date.day), [16, 2]);
    expect(result.first.sync, SyncState.waiting);
    expect(result.first.clockIn, DateTime(2026, 11, 16, 7, 45));
    expect(result.first.flags, ['offline']);
  });

  test('absen pulang ditolak menimpa hari yang ada → Ditolak, jam masuk tetap', () {
    final result = mergeQueue(
      [day2],
      [
        queued(
          'B',
          eventType: 'clock_out',
          status: QueueStatus.rejected,
          deviceTime: DateTime(2026, 11, 2, 16, 5),
        ),
      ],
      month,
    );

    expect(result.single.sync, SyncState.rejected);
    expect(result.single.clockIn, DateTime(2026, 11, 2, 7, 50));
    expect(result.single.clockOut, DateTime(2026, 11, 2, 16, 5));
  });

  test('absen bawahan & bulan lain diabaikan', () {
    final result = mergeQueue(
      [day2],
      [
        queued('P', kind: queueKindProxy),
        queued('O', deviceTime: DateTime(2026, 10, 30)),
      ],
      month,
    );
    expect(result.single.sync, SyncState.sent);
  });
}
