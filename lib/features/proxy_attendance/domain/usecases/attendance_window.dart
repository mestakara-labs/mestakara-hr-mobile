import '../../../schedule/domain/schedule_entities.dart';
import '../proxy_attendance_entities.dart';

/// Jendela absen tetap berlaku untuk absen oleh atasan (PROXY-13).
///
/// true jika [now] berada di jendela masuk/pulang [day]; false jika di luar.
/// null jika tidak ada jadwal hari ini atau hari libur.
/// Ini pratinjau di HP — server tetap yang memutuskan.
bool? isInsideAttendanceWindow(ScheduleDay? day, ProxyEventType type, DateTime now) {
  if (day == null || day.isOff) return null;
  final isIn = type.isClockIn;
  final open = day.at(isIn ? day.checkinOpen : day.checkoutOpen);
  final close = day.at(isIn ? day.checkinClose : day.checkoutClose);
  return open != null && close != null && !now.isBefore(open) && !now.isAfter(close);
}
