import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_queue_repository.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/usecases/submit_clock.dart';
import 'package:mestakara_hr_mobile/features/field_duty/domain/field_duty_entities.dart';
import 'package:mestakara_hr_mobile/features/locations/domain/location_entities.dart';
import 'package:mestakara_hr_mobile/features/wellbeing/domain/wellbeing_entities.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockQueue extends Mock implements AttendanceQueueRepository {}

final _now = DateTime(2026, 11, 16, 7, 45);
final _serverTime = DateTime(2026, 11, 16, 7, 46);

const _inside = AreaCheck(nearest: blokA, distanceM: 29, inside: true);
const _outside = AreaCheck(nearest: blokA, distanceM: 400, inside: false);

ClockRequest _request({
  bool online = true,
  AreaCheck area = _inside,
  ClockEventType type = ClockEventType.clockIn,
  MoodNote? note,
  FieldDutyInfo? fieldDuty,
}) => ClockRequest(
  userId: 'u1',
  type: type,
  fix: fixA,
  area: area,
  integrity: integrityJson,
  online: online,
  shift: shiftPagi,
  mood: Mood.senang,
  note: note,
  fieldDuty: fieldDuty,
);

void main() {
  late _MockQueue queue;
  late List<String> calls;
  Map<String, SyncResult> syncAnswer = {};

  setUpAll(() => registerFallbackValue(
    ClockEvent(
      id: '',
      userId: '',
      type: ClockEventType.clockIn,
      deviceTime: DateTime(2026),
      latitude: 0,
      longitude: 0,
      accuracyM: 0,
      isOffline: false,
      integrity: const {},
      locationLabel: '',
    ),
  ));

  setUp(() {
    queue = _MockQueue();
    calls = [];
    syncAnswer = {};
    when(() => queue.addClock(any())).thenAnswer((i) async {
      calls.add('add');
      return const Ok(null);
    });
    when(() => queue.replaceClock(any())).thenAnswer((_) async {
      calls.add('replace');
      return const Ok(null);
    });
  });

  SubmitClock useCase() => SubmitClock(
    queue,
    syncNow: () async {
      calls.add('sync');
      return syncAnswer;
    },
    newId: () => 'E1',
    now: () => _now,
  );

  ClockEvent added() => verify(() => queue.addClock(captureAny())).captured.single as ClockEvent;

  test('online & diterima → disimpan DULU, lalu dikirim; waktu server dipakai', () async {
    syncAnswer = {
      'E1': SyncResult(id: 'E1', accepted: true, occurredAt: _serverTime, attendanceLabel: 'Tepat waktu'),
    };

    final outcome = (await useCase()(_request())).valueOrNull!;

    expect(calls, ['add', 'sync']);
    final e = added();
    expect(e.id, 'E1');
    expect(e.isOffline, isFalse);
    expect(e.deviceTime, _now);
    expect(e.latitude, fixA.latitude);
    expect(e.integrity, integrityJson);
    expect(e.locationLabel, 'Kebun Blok A · dalam area');

    expect(outcome.status, SendStatus.sent);
    expect(outcome.time, _serverTime);
    expect(outcome.isOffline, isFalse);
    expect(outcome.attendanceLabel, 'Tepat waktu');
    expect(outcome.locationLabel, 'Kebun Blok A · dalam area');
    expect(outcome.shiftLabel, 'Pagi · 08.00–16.00');
    expect(outcome.checkoutWindow, '16.00 – 20.00');
    expect(outcome.mood, Mood.senang);
    verifyNever(() => queue.replaceClock(any()));
  });

  test('offline → disimpan dengan jam HP, tidak dikirim: "Tersimpan – Menunggu Sinyal"', () async {
    final outcome = (await useCase()(_request(online: false))).valueOrNull!;

    expect(calls, ['add']);
    expect(added().isOffline, isTrue);
    expect(outcome.status, SendStatus.waiting);
    expect(outcome.time, _now);
    expect(outcome.isOffline, isTrue);
    expect(outcome.locationLabel, 'Kebun Blok A · pratinjau');
    verifyNever(() => queue.replaceClock(any()));
  });

  test('online tapi server tak terjangkau → ditandai offline (jam HP), tetap di antrean', () async {
    final outcome = (await useCase()(_request())).valueOrNull!;

    expect(calls, ['add', 'sync', 'replace']);
    final replaced = verify(() => queue.replaceClock(captureAny())).captured.single as ClockEvent;
    expect(replaced.id, 'E1');
    expect(replaced.isOffline, isTrue);
    expect(replaced.deviceTime, _now);
    expect(outcome.status, SendStatus.waiting);
    expect(outcome.isOffline, isTrue);
    expect(outcome.time, _now);
  });

  test('ditolak server → alasan server ditampilkan, tidak ditandai offline', () async {
    syncAnswer = {
      'E1': const SyncResult(id: 'E1', accepted: false, message: 'Sudah absen masuk pukul 07.40'),
    };

    final outcome = (await useCase()(_request())).valueOrNull!;

    expect(outcome.status, SendStatus.rejected);
    expect(outcome.rejectReason, 'Sudah absen masuk pukul 07.40');
    expect(outcome.locationLabel, 'Kebun Blok A · dalam area');
    expect(outcome.isOffline, isFalse);
    verifyNever(() => queue.replaceClock(any()));
  });

  test('di luar area tetap disimpan & dikirim (server yang memutuskan)', () async {
    syncAnswer = {'E1': const SyncResult(id: 'E1', accepted: true)};
    final outcome = (await useCase()(_request(area: _outside))).valueOrNull!;

    expect(added().locationLabel, 'Kebun Blok A · luar area');
    expect(outcome.status, SendStatus.sent);
    expect(outcome.time, _now); // tanpa occurred_at dari server → jam HP
  });

  test('tanpa lokasi kerja → "Lokasi kerja"', () async {
    await useCase()(
      _request(online: false, area: const AreaCheck(nearest: null, distanceM: double.infinity, inside: false)),
    );
    expect(added().locationLabel, 'Lokasi kerja · luar area');
  });

  test('mode Dinas Luar → label "Dinas luar" & keterangan ikut', () async {
    const info = FieldDutyInfo(destination: 'Dinas', agenda: 'Rapat', estimatedEnd: '15:00');
    syncAnswer = {'E1': const SyncResult(id: 'E1', accepted: true)};

    final outcome = (await useCase()(_request(fieldDuty: info))).valueOrNull!;

    final e = added();
    expect(e.isFieldDuty, isTrue);
    expect(e.fieldDuty, same(info));
    expect(e.locationLabel, 'Dinas luar');
    expect(outcome.isFieldDuty, isTrue);
    expect(outcome.locationLabel, 'Dinas luar');
  });

  test('jumlah curhat: 1 bila ada isi, 0 bila kosong', () async {
    final withNote = await useCase()(_request(online: false, note: const MoodNote(text: 'Capek')));
    expect(withNote.valueOrNull!.noteCount, 1);
    final empty = await useCase()(_request(online: false, note: const MoodNote(text: '  ')));
    expect(empty.valueOrNull!.noteCount, 0);
  });

  test('gagal disimpan di HP → Err dan tidak dikirim', () async {
    when(() => queue.addClock(any())).thenAnswer((_) async => const Err(UnexpectedFailure()));

    final result = await useCase()(_request());

    expect((result as Err).failure, isA<UnexpectedFailure>());
    expect(calls, isEmpty);
  });

  test('absen pulang → isClockIn false', () async {
    final outcome = await useCase()(_request(online: false, type: ClockEventType.clockOut));
    expect(outcome.valueOrNull!.isClockIn, isFalse);
    expect(added().type, ClockEventType.clockOut);
  });
}
