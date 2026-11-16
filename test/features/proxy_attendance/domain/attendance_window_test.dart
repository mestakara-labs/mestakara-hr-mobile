import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/domain/proxy_attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/domain/usecases/attendance_window.dart';
import 'package:mestakara_hr_mobile/features/schedule/domain/schedule_entities.dart';

ScheduleDay _day({bool isOff = false, String? checkinOpen = '07:30'}) => ScheduleDay(
  date: DateTime(2026, 11, 16),
  shiftCode: isOff ? 'L' : 'P',
  shiftName: isOff ? 'Libur' : 'Pagi',
  isOff: isOff,
  startTime: '08:00',
  endTime: '16:00',
  checkinOpen: checkinOpen,
  checkinClose: '08:10',
  checkoutOpen: '16:00',
  checkoutClose: '20:00',
);

DateTime _at(int h, int m) => DateTime(2026, 11, 16, h, m);

void main() {
  const masuk = ProxyEventType.clockIn;
  const pulang = ProxyEventType.clockOut;

  test('tanpa jadwal -> null', () {
    expect(isInsideAttendanceWindow(null, masuk, _at(8, 0)), isNull);
  });

  test('hari libur -> null', () {
    expect(isInsideAttendanceWindow(_day(isOff: true), masuk, _at(8, 0)), isNull);
  });

  test('masuk di dalam jendela, termasuk batas buka & tutup', () {
    expect(isInsideAttendanceWindow(_day(), masuk, _at(7, 30)), isTrue);
    expect(isInsideAttendanceWindow(_day(), masuk, _at(8, 0)), isTrue);
    expect(isInsideAttendanceWindow(_day(), masuk, _at(8, 10)), isTrue);
  });

  test('masuk di luar jendela', () {
    expect(isInsideAttendanceWindow(_day(), masuk, _at(7, 29)), isFalse);
    expect(isInsideAttendanceWindow(_day(), masuk, _at(8, 11)), isFalse);
  });

  test('pulang memakai jendela pulang', () {
    expect(isInsideAttendanceWindow(_day(), pulang, _at(17, 0)), isTrue);
    expect(isInsideAttendanceWindow(_day(), pulang, _at(8, 0)), isFalse);
  });

  test('jam jendela kosong -> di luar jendela', () {
    expect(isInsideAttendanceWindow(_day(checkinOpen: null), masuk, _at(8, 0)), isFalse);
  });
}
