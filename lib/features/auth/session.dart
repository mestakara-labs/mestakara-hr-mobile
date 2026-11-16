import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/token_storage.dart';
import '../attendance/attendance_queue.dart';
import 'auth_api.dart';
import 'auth_models.dart';

/// Keadaan sesi login.
enum SessionStatus { checking, loggedOut, loggedIn }

/// Langkah saat aplikasi dibuka. Ditampilkan sebagai bar progres + teks
/// di layar splash.
enum StartupStep {
  preparing(0.15, 'Menyiapkan aplikasi…'),
  checkingSession(0.45, 'Memeriksa sesi…'),
  loadingProfile(0.75, 'Memuat data…'),
  done(1.0, 'Siap');

  const StartupStep(this.progress, this.label);

  /// Isi bar progres, 0.0 – 1.0.
  final double progress;
  final String label;
}

class SessionState {
  const SessionState({
    required this.status,
    this.user,
    this.expiredNotice,
    this.startupStep = StartupStep.preparing,
  });

  final SessionStatus status;
  final AppUser? user;

  /// Langkah startup saat ini (hanya berarti selama status = checking).
  final StartupStep startupStep;

  /// Diisi saat sesi berakhir otomatis, ditampilkan di layar login (AUTH-14).
  final String? expiredNotice;
}

/// Mengatur login, logout, dan sesi berakhir.
///
/// Pemakaian:
///   final user = ref.watch(sessionProvider).user;
///   ref.read(sessionProvider.notifier).login(id, password);
class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() {
    // Dipanggil ApiClient saat refresh token tidak berlaku lagi.
    Api.onSessionExpired = _onExpired;
    _restore();
    return const SessionState(status: SessionStatus.checking);
  }

  /// Splash tampil minimal selama ini agar animasinya terlihat utuh.
  static const _minSplashDuration = Duration(seconds: 2);

  /// Saat aplikasi dibuka (layar splash):
  ///   1. Menyiapkan aplikasi
  ///   2. Memeriksa sesi  — ada token tersimpan?
  ///   3. Memuat data     — ambil profil (boleh dari cache bila offline)
  ///   4. Selesai         — router pindah ke beranda atau login
  Future<void> _restore() async {
    // Tunggu build() selesai dulu; state tidak boleh diubah di dalam build().
    await Future<void>.delayed(Duration.zero);

    final timer = Stopwatch()..start();
    SessionState result = const SessionState(status: SessionStatus.loggedOut);

    _setStep(StartupStep.checkingSession);
    final token = await TokenStorage.readRefreshToken();
    if (token != null) {
      _setStep(StartupStep.loadingProfile);
      try {
        final user = await AuthApi.me();
        result = SessionState(status: SessionStatus.loggedIn, user: user);
      } catch (_) {
        // Profil gagal dimuat dan tidak ada cache → login ulang.
      }
    }

    // Tampilkan bar penuh sebentar, dan tunggu sampai durasi minimal.
    _setStep(StartupStep.done);
    final remaining = _minSplashDuration - timer.elapsed;
    final wait = remaining > const Duration(milliseconds: 300)
        ? remaining
        : const Duration(milliseconds: 300);
    await Future<void>.delayed(wait);

    state = result;
  }

  void _setStep(StartupStep step) =>
      state = SessionState(status: SessionStatus.checking, startupStep: step);

  Future<void> login(String login, String password) async {
    final user = await AuthApi.login(login, password);
    state = SessionState(status: SessionStatus.loggedIn, user: user);
  }

  /// Muat ulang profil & kemampuan dari server.
  Future<void> refreshUser() async {
    final user = await AuthApi.me();
    state = SessionState(status: SessionStatus.loggedIn, user: user);
  }

  /// Logout ditolak bila masih ada absen belum terkirim (AUTH-11).
  /// Mengembalikan jumlah absen tertunda; 0 berarti logout berhasil.
  Future<int> logout() async {
    final userId = state.user?.id;
    if (userId != null) {
      final unsent = await AttendanceQueue.unsentCount(userId);
      if (unsent > 0) return unsent;
    }
    await AuthApi.logout();
    state = const SessionState(status: SessionStatus.loggedOut);
    return 0;
  }

  Future<void> _onExpired() async {
    final userId = await TokenStorage.readUserId();
    final unsent = userId == null ? 0 : await AttendanceQueue.unsentCount(userId);
    state = SessionState(
      status: SessionStatus.loggedOut,
      expiredNotice: unsent > 0
          ? '$unsent absen tertunda tetap aman di HP dan dikirim setelah Anda '
              'masuk dengan akun yang sama.'
          : 'Silakan masuk lagi untuk melanjutkan.',
    );
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);

/// Pengguna yang sedang login. Hanya dipakai di layar setelah login.
final currentUserProvider = Provider<AppUser>((ref) {
  final user = ref.watch(sessionProvider).user;
  if (user == null) throw StateError('Belum login');
  return user;
});
