import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/domain/proxy_attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/domain/proxy_attendance_repository.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/domain/usecases/submit_proxy_attendance.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockRepo extends Mock implements ProxyAttendanceRepository {}

final _now = DateTime(2026, 11, 16, 7, 45);

ProxySubmission _submission(List<Subordinate> subs) => ProxySubmission(
  recordedById: 'U1',
  subordinates: subs,
  eventType: ProxyEventType.clockIn,
  latitude: -6.77,
  longitude: 107.61,
  accuracyM: 12.5,
  integrity: const {'rooted': false},
);

void main() {
  late _MockRepo repo;
  late SubmitProxyAttendance useCase;
  late List<ProxyEntry> sent;

  setUpAll(() => registerFallbackValue(<ProxyEntry>[]));

  setUp(() {
    repo = _MockRepo();
    var n = 0;
    useCase = SubmitProxyAttendance(repo, newId: () => 'id-${++n}', now: () => _now);
    sent = [];
  });

  void answer(Result<Map<String, ProxySendResult>> result) {
    when(() => repo.submit(any())).thenAnswer((inv) async {
      sent = inv.positionalArguments.first as List<ProxyEntry>;
      return result;
    });
  }

  test('tanpa bawahan -> ValidationFailure, tidak ada yang dikirim', () async {
    final r = await useCase(_submission([]));
    expect((r as Err).failure, isA<ValidationFailure>());
    verifyNever(() => repo.submit(any()));
  });

  test('satu absen per bawahan: UUID sendiri, waktu & GPS atasan yang sama', () async {
    answer(const Ok({}));
    await useCase(_submission([subordinate('1', 'Andi'), subordinate('2', 'Sari')]));

    expect(sent.map((e) => e.id), ['id-1', 'id-2']);
    expect(sent.map((e) => e.subordinate.id), ['1', '2']);
    for (final e in sent) {
      expect(e.recordedById, 'U1');
      expect(e.eventType, ProxyEventType.clockIn);
      expect(e.time, _now);
      expect(e.latitude, -6.77);
      expect(e.longitude, 107.61);
      expect(e.accuracyM, 12.5);
      expect(e.integrity, {'rooted': false});
    }
  });

  test('hasil per bawahan: diterima, ditolak (dengan alasan), menunggu', () async {
    answer(const Ok({
      'id-1': ProxySendResult(accepted: true),
      'id-2': ProxySendResult(accepted: false, message: 'Sudah diabsenkan'),
    }));
    final r = await useCase(_submission([
      subordinate('1', 'Andi'),
      subordinate('2', 'Sari'),
      subordinate('3', 'Tono'),
    ]));

    final outcome = (r as Ok<ProxyOutcome>).value;
    expect(outcome.eventType, ProxyEventType.clockIn);
    expect(outcome.time, _now);
    expect(outcome.accuracyM, 12.5);
    expect(outcome.items.map((i) => i.status), [
      ProxyItemStatus.accepted,
      ProxyItemStatus.rejected,
      ProxyItemStatus.waiting,
    ]);
    expect(outcome.items[1].message, 'Sudah diabsenkan');
    expect(outcome.items[2].message, isNull);
    expect(outcome.count(ProxyItemStatus.waiting), 1);
  });

  test('gagal menyimpan ke antrean -> Failure diteruskan', () async {
    answer(const Err(UnexpectedFailure()));
    final r = await useCase(_submission([subordinate('1', 'Andi')]));
    expect((r as Err).failure, isA<UnexpectedFailure>());
  });
}
