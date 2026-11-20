import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/formatters.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/features/attendance/data/attendance_mapper.dart';
import 'package:mestakara_hr_mobile/features/attendance/domain/attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/field_duty/domain/field_duty_entities.dart';
import 'package:mestakara_hr_mobile/features/wellbeing/domain/wellbeing_entities.dart';

import '../fixtures.dart';

ClockEvent _event({
  ClockEventType type = ClockEventType.clockIn,
  bool isOffline = false,
  Mood? mood,
  MoodNote? note,
  FieldDutyInfo? fieldDuty,
}) => ClockEvent(
  id: 'E1',
  userId: 'u1',
  type: type,
  deviceTime: DateTime(2026, 11, 16, 7, 45, 10),
  latitude: -6.77125,
  longitude: 107.61072,
  accuracyM: 7.5,
  isOffline: isOffline,
  integrity: integrityJson,
  locationLabel: 'Kebun Blok A · dalam area',
  mood: mood,
  note: note,
  fieldDuty: fieldDuty,
);

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  group('clockEventToPayload', () {
    test('kunci & nilai sama persis dengan payload sebelum refactor', () {
      final payload = clockEventToPayload(
        _event(mood: Mood.senang, note: const MoodNote(text: ' Halo ', tags: {'a'})),
        deviceId: 'DEV-1',
      );
      // Urutan & nama kunci = clock_service.dart lama (lihat mock_attendance.dart).
      expect(payload.keys.toList(), [
        'id',
        'event_type',
        'device_time',
        'latitude',
        'longitude',
        'accuracy_m',
        'device_id',
        'is_offline',
        'integrity',
        'mood',
        'note',
        'attendance_mode',
        'field_duty',
      ]);
      expect(payload, {
        'id': 'E1',
        'event_type': 'clock_in',
        'device_time': Fmt.apiDateTime(DateTime(2026, 11, 16, 7, 45, 10)),
        'latitude': -6.77125,
        'longitude': 107.61072,
        'accuracy_m': 7.5,
        'device_id': 'DEV-1',
        'is_offline': false,
        'integrity': integrityJson,
        'mood': 'senang',
        'note': {
          'text': 'Halo',
          'tags': ['a'],
          'is_anonymous': false,
        },
        'attendance_mode': 'regular',
        'field_duty': null,
      });
    });

    test('tanpa mood & curhat kosong → null; absen pulang → clock_out', () {
      final payload = clockEventToPayload(
        _event(type: ClockEventType.clockOut, note: const MoodNote(text: '  ')),
        deviceId: 'D',
      );
      expect(payload['event_type'], 'clock_out');
      expect(payload['mood'], isNull);
      expect(payload['note'], isNull);
    });

    test('mode Dinas Luar mengisi attendance_mode & field_duty', () {
      final payload = clockEventToPayload(
        _event(
          fieldDuty: const FieldDutyInfo(destination: 'Dinas', agenda: 'Rapat', estimatedEnd: '15:00'),
        ),
        deviceId: 'D',
      );
      expect(payload['attendance_mode'], 'field_duty');
      expect(payload['field_duty'], {
        'destination': 'Dinas',
        'agenda': 'Rapat',
        'party': null,
        'estimated_end': '15:00',
        'letter_number': null,
        'attachment_name': null,
      });
    });
  });

  test('clockEventToQueued: judul, subjudul, dan kind self', () {
    final q = clockEventToQueued(_event(isOffline: true), deviceId: 'D');
    expect(q.kind, 'self');
    expect(q.eventType, 'clock_in');
    expect(q.title, 'Absen Masuk · Sen, 16 Nov');
    expect(q.subtitle, 'Kebun Blok A · dalam area (pratinjau)');
    expect(q.isOffline, isTrue);
    expect(q.status, QueueStatus.pending);
  });

  group('baris antrean', () {
    test('format kolom tetap (antrean lama di HP harus terbaca)', () {
      final row = queuedEventToRow(
        queued('Q1', status: QueueStatus.rejected, rejectReason: 'Ditolak: periode dikunci'),
      );
      expect(row, {
        'id': 'Q1',
        'user_id': 'u1',
        'kind': 'self',
        'event_type': 'clock_in',
        'device_time': '2026-11-16T07:45:00.000',
        'title': 'Absen Masuk · Sen, 16 Nov',
        'subtitle': 'Kebun Blok A · dalam area (pratinjau)',
        'payload': jsonEncode({'id': 'Q1', 'is_offline': false}),
        'status': 'rejected',
        'reject_reason': 'Ditolak: periode dikunci',
        'last_attempt_at': null,
        'created_at': '2026-11-16T07:45:00.000',
      });
    });

    test('baris yang ditulis versi lama terbaca utuh', () {
      final q = queuedEventFromRow({
        'id': 'OLD',
        'user_id': 'u9',
        'kind': 'proxy',
        'event_type': 'clock_out',
        'device_time': '2026-10-01T16:05:00.000',
        'title': 'Andi',
        'subtitle': 'Pulang · oleh atasan',
        'payload': '{"id":"OLD","is_offline":true,"employee_name":"Andi"}',
        'status': 'sending',
        'reject_reason': null,
        'last_attempt_at': '2026-10-01T16:06:00.000',
        'created_at': '2026-10-01T16:05:01.000',
      });
      expect(q.kind, 'proxy');
      expect(q.isClockIn, isFalse);
      expect(q.isOffline, isTrue);
      expect(q.status, QueueStatus.sending);
      expect(q.payload['employee_name'], 'Andi');
      expect(q.lastAttemptAt, DateTime(2026, 10, 1, 16, 6));
    });
  });

  group('syncResultFromJson', () {
    test('diterima: waktu server & label kehadiran', () {
      final r = syncResultFromJson({
        'id': 'E1',
        'status': 'accepted',
        'occurred_at': '2026-11-16T07:46:00.000',
        'attendance_label': 'Tepat waktu',
      });
      expect(r.accepted, isTrue);
      expect(r.message, isNull);
      expect(r.occurredAt, DateTime(2026, 11, 16, 7, 46));
      expect(r.attendanceLabel, 'Tepat waktu');
    });

    test('ditolak: alasan server, atau "Ditolak server" bila kosong', () {
      expect(
        syncResultFromJson({'id': 1, 'status': 'rejected', 'message': 'Ditolak: periode dikunci'}).message,
        'Ditolak: periode dikunci',
      );
      final r = syncResultFromJson({'id': 2, 'status': 'rejected'});
      expect(r.id, '2');
      expect(r.accepted, isFalse);
      expect(r.message, 'Ditolak server');
    });
  });

  test('shiftInfoFromJson & label', () {
    final s = shiftInfoFromJson({
      'shift_name': 'Pagi',
      'start_time': '08:00',
      'end_time': '16:00',
      'checkin_open': '07:30',
      'checkin_close': '08:10',
      'checkout_open': '16:00',
      'checkout_close': '20:00',
    });
    expect(s.label, 'Pagi · 08.00–16.00');
    expect(s.window(true), '07.30 – 08.10');
    expect(s.window(false), '16.00 – 20.00');
    expect(s.onTimeLabel, isNull); // server lama: tanpa on_time_until
  });

  test('shiftInfoFromJson: jendela masuk sampai selesai shift + on_time_until', () {
    final s = shiftInfoFromJson({
      'shift_name': 'Demo Mobile Pagi',
      'start_time': '07:00',
      'end_time': '17:00',
      'checkin_open': '04:00',
      'checkin_close': '17:00',
      'on_time_until': '07:10',
      'checkout_open': '07:00',
      'checkout_close': '23:00',
    });
    expect(s.window(true), '04.00 – 17.00');
    expect(s.onTimeLabel, '07.10');
  });

  test('historyDayFromJson: status kirim mengikuti ada/tidaknya jam absen', () {
    final worked = historyDayFromJson({'date': '2026-11-02', 'code': 'K', 'clock_in': '2026-11-02T07:50:00'});
    final off = historyDayFromJson({'date': '2026-11-01', 'code': 'L'});
    expect(worked.sync, SyncState.sent);
    expect(off.sync, SyncState.none);
    expect(off.isOff, isTrue);
  });
}
