import '../../schedule/domain/schedule_entities.dart';

/// Penjadwal pengingat absen di HP (NOTIF-01).
///
/// Kontrak ini ada agar fitur lain (jadwal shift, beranda) bisa meminta
/// penjadwalan ulang tanpa mengenal plugin notifikasi. Implementasi:
/// data/local_notifications.dart; provider-nya di lib/app/providers.dart.
///
/// Bukan repository: tidak mengembalikan Result. Kegagalan plugin dibiarkan
/// sampai ke pemanggil, sama seperti sebelum refactor.
abstract interface class ReminderScheduler {
  /// Ganti semua pengingat dengan jadwal [days] (hanya hari kerja ke depan,
  /// lihat planAttendanceReminders).
  Future<void> scheduleShiftReminders(List<ScheduleDay> days);
}
