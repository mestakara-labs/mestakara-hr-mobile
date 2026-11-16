import 'package:mestakara_hr_mobile/features/proxy_attendance/domain/proxy_attendance_entities.dart';

/// Data contoh untuk tes absen oleh atasan.

Subordinate subordinate(
  String id,
  String name, {
  SubordinateClock? clockIn,
  SubordinateClock? clockOut,
}) => Subordinate(
  id: id,
  name: name,
  nik: '3201$id',
  positionName: 'Pemetik',
  groupName: 'Regu Petik A',
  clockIn: clockIn,
  clockOut: clockOut,
);

SubordinateClock clockAt(int hour, {String byName = 'Budi S.'}) =>
    SubordinateClock(time: DateTime(2026, 11, 16, hour), byName: byName);
