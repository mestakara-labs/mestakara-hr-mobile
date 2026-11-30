import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/attendance/data/attendance_queue_repository_impl.dart';
import '../features/attendance/domain/attendance_entities.dart';
import '../features/attendance/domain/attendance_queue_repository.dart';
import '../features/attendance/presentation/attendance_providers.dart';
import '../features/locations/data/gps_service.dart';
import '../features/locations/domain/location_entities.dart';
import '../features/notifications/data/local_notifications.dart';
import '../features/notifications/domain/reminder_scheduler.dart';
import '../features/notifications/presentation/push_controller.dart';
import '../features/schedule/data/schedule_repository_impl.dart';
import '../features/schedule/domain/schedule_repository.dart';

// Sesi login (sessionProvider, currentUserProvider, …) adalah state seluruh
// aplikasi milik fitur auth. Diteruskan dari sini agar fitur lain tidak
// import `presentation/` auth secara langsung.
export '../features/auth/presentation/auth_providers.dart'
    show
        SessionController,
        SessionState,
        SessionStatus,
        StartupStep,
        currentUserProvider,
        sessionProvider;

// Pesan kegagalan GPS (izin ditolak, GPS mati, lokasi tidak ditemukan),
// ditangkap layar yang memakai [gpsBestFixProvider].
export '../features/locations/data/gps_service.dart' show GpsException;

// Lokasi kerja karyawan (kontrak domain lokasi, cache di HP), dipakai layar
// absen untuk pratinjau cek area. Di tes, ganti dengan
// `workLocationsProvider.overrideWith(...)`.
export '../features/locations/presentation/locations_providers.dart' show workLocationsProvider;

// Isi antrean absen di HP (beranda: banner tertunda; absen bawahan: muat
// ulang daftar saat antrean berubah). Milik fitur absensi.
export '../features/attendance/presentation/attendance_providers.dart' show queueProvider;

/// Provider lintas fitur (composition root).
///
/// Kenapa di sini, bukan di fitur pemiliknya: provider butuh Riverpod
/// sehingga tidak boleh di `domain/`, sedangkan fitur lain hanya boleh
/// import `domain/` fitur pemilik (tool/check_imports.dart). File di lib/app/
/// boleh merangkai implementasi `data/` mana pun, jadi fitur pemakai cukup
/// mengenal kontrak domain-nya.

/// Penjadwal pengingat absen (NOTIF-01), dipakai jadwal shift & beranda.
/// Di tes, ganti dengan `reminderSchedulerProvider.overrideWithValue(...)`.
final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => const LocalReminderScheduler(),
);

/// Jadwal shift untuk fitur lain (kontrak domain jadwal), mis. jendela absen
/// di layar absen bawahan (PROXY-13). Mengikuti `scheduleRepositoryProvider`,
/// jadi di tes cukup override provider itu.
final sharedScheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ref.watch(scheduleRepositoryProvider),
);

/// Pengambil titik GPS terbaik dari beberapa sampel (ATT-01), lihat
/// [GpsService.bestFix]. Melempar [GpsException] bila gagal.
typedef GpsBestFix = Future<GpsFix> Function({
  void Function(int done, GpsFix latest)? onProgress,
});

/// Dipakai layar absen bawahan (posisi GPS atasan, PROXY-05).
/// Di tes, ganti dengan `gpsBestFixProvider.overrideWithValue(...)`.
final gpsBestFixProvider = Provider<GpsBestFix>((ref) => GpsService.bestFix);

/// Jumlah titik GPS yang diambil per absen ("Titik 3 dari 5").
const gpsSamples = GpsService.samples;

/// Kirim antrean absen sekarang (lihat SyncQueue). Hasil per id absen;
/// absen yang belum sempat terkirim tidak ada di hasil.
typedef SyncAttendance = Future<Map<String, SyncResult>> Function();

/// Dipakai pemicu sinkron di app.dart dan absen bawahan (PROXY).
/// Di tes, ganti dengan `syncAttendanceProvider.overrideWithValue(...)`.
final syncAttendanceProvider = Provider<SyncAttendance>(
  (ref) => ref.watch(syncQueueProvider).call,
);

/// Antrean absen di HP (kontrak domain absensi), dipakai absen bawahan
/// untuk menyimpan absen kind 'proxy'.
final sharedAttendanceQueueProvider = Provider<AttendanceQueueRepository>(
  (ref) => ref.watch(attendanceQueueRepositoryProvider),
);

/// Hapus token push perangkat di server, dipanggil sebelum logout (token
/// login masih berlaku). Push milik fitur notifikasi, bukan domain auth.
final unregisterPushTokenProvider = Provider<Future<void> Function()>(
  (ref) => ref.watch(pushControllerProvider).unregisterToken,
);

/// Jumlah absen belum terkirim milik pengguna tersebut. Logout ditahan
/// selama masih ada (AUTH-11). Melempar Failure bila antrean tak terbaca.
final unsentAttendanceCountProvider = Provider<Future<int> Function(String userId)>((ref) {
  final queue = ref.watch(attendanceQueueRepositoryProvider);
  return (userId) async => unsentOf((await queue.all(userId)).valueOrThrow).length;
});
