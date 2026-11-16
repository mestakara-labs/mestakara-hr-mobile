import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/notifications/domain/attendance_reminders.dart';
import 'package:mestakara_hr_mobile/features/notifications/domain/notifications_entities.dart';
import 'package:mestakara_hr_mobile/features/schedule/domain/schedule_entities.dart';

ScheduleDay _work(DateTime date, {String? checkinOpen = '07:30', String? endTime = '16:00'}) =>
    ScheduleDay(
      date: date,
      shiftCode: 'P',
      shiftName: 'Pagi',
      isOff: false,
      startTime: '08:00',
      endTime: endTime,
      checkinOpen: checkinOpen,
    );

ScheduleDay _off(DateTime date) =>
    ScheduleDay(date: date, shiftCode: 'L', shiftName: 'Libur', isOff: true);

void main() {
  // Senin 16 Nov 2026, pukul 06.00.
  final now = DateTime(2026, 11, 16, 6);

  test('hari kerja -> pengingat masuk saat jendela dibuka & pulang saat shift selesai', () {
    final day = _work(DateTime(2026, 11, 16));
    final r = planAttendanceReminders([day], now: now);

    expect(r.map((e) => e.kind), [AttendanceReminderKind.clockIn, AttendanceReminderKind.clockOut]);
    expect(r[0].at, DateTime(2026, 11, 16, 7, 30));
    expect(r[1].at, DateTime(2026, 11, 16, 16));
    expect(r[0].day, same(day));
  });

  test('hari libur dilewati', () {
    expect(planAttendanceReminders([_off(DateTime(2026, 11, 17))], now: now), isEmpty);
  });

  test('waktu yang sudah lewat tidak dijadwalkan', () {
    // Pukul 10.00: jendela masuk sudah lewat, pulang belum.
    final r = planAttendanceReminders(
      [_work(DateTime(2026, 11, 16))],
      now: DateTime(2026, 11, 16, 10),
    );
    expect(r.single.kind, AttendanceReminderKind.clockOut);
  });

  test('hanya 7 hari ke depan', () {
    final r = planAttendanceReminders([
      _work(DateTime(2026, 11, 22)), // H+6
      _work(DateTime(2026, 11, 23)), // H+7: 07.30 > batas 06.00, lewat
    ], now: now);
    expect(r.map((e) => e.day.date).toSet(), {DateTime(2026, 11, 22)});
  });

  test('jam kosong -> pengingat itu dilewati', () {
    final r = planAttendanceReminders([
      _work(DateTime(2026, 11, 17), checkinOpen: null),
      _work(DateTime(2026, 11, 18), endTime: null),
    ], now: now);
    expect(r.map((e) => (e.day.date.day, e.kind)), [
      (17, AttendanceReminderKind.clockOut),
      (18, AttendanceReminderKind.clockIn),
    ]);
  });

  test('urutan mengikuti urutan hari, masuk sebelum pulang', () {
    final r = planAttendanceReminders([
      _work(DateTime(2026, 11, 18)),
      _work(DateTime(2026, 11, 17)),
    ], now: now);
    expect(r.map((e) => (e.day.date.day, e.kind)), [
      (18, AttendanceReminderKind.clockIn),
      (18, AttendanceReminderKind.clockOut),
      (17, AttendanceReminderKind.clockIn),
      (17, AttendanceReminderKind.clockOut),
    ]);
  });
}
