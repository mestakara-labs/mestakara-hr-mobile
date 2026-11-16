/// Aturan isi beranda (PRD 4.2): jenis kartu utama, tombol absen, salam,
/// dan rentang "Jadwal Minggu Ini". Teksnya di presentation/home_labels.dart.
library;

import '../../../auth/domain/auth_entities.dart';
import '../home_entities.dart';

/// Jenis kartu utama beranda.
enum HomeMode {
  /// A. Absen sendiri (Casual) → kartu jam + tombol Absen Masuk/Pulang.
  selfClock,

  /// B. Hanya absenkan bawahan → kartu jumlah bawahan + tombol Absenkan.
  supervisor,

  /// C. Tidak punya fitur absen → pesan penjelasan (HOME-04).
  noAttendance,
}

HomeMode homeModeOf(Capabilities c) {
  if (c.canClockSelf) return HomeMode.selfClock;
  if (c.canClockForSubordinates) return HomeMode.supervisor;
  return HomeMode.noAttendance;
}

/// Keadaan tombol di kartu jam (HOME-01, HOME-02).
enum TodayClockAction {
  /// Tidak ada shift hari ini.
  dayOff,

  /// Absen masuk & pulang sudah tercatat.
  done,

  clockIn,
  clockOut,
}

TodayClockAction todayClockAction(TodayInfo t) {
  if (t.shift == null) return TodayClockAction.dayOff;
  if (t.clockIn != null && t.clockOut != null) return TodayClockAction.done;
  return t.clockIn == null ? TodayClockAction.clockIn : TodayClockAction.clockOut;
}

/// Bagian hari untuk salam "Selamat pagi/siang/sore/malam".
enum DayPart { morning, noon, afternoon, night }

DayPart dayPartOf(DateTime t) {
  if (t.hour < 11) return DayPart.morning;
  if (t.hour < 15) return DayPart.noon;
  if (t.hour < 19) return DayPart.afternoon;
  return DayPart.night;
}

/// Senin–Minggu pekan yang memuat [now] (tanpa jam).
({DateTime monday, DateTime sunday}) weekOf(DateTime now) {
  final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
  return (monday: monday, sunday: monday.add(const Duration(days: 6)));
}
