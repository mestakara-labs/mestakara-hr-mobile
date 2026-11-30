import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart'
    show unregisterPushTokenProvider, unsentAttendanceCountProvider;
import '../../../core/api_client.dart';
import '../../../core/domain/result.dart';
import '../data/auth_repository_impl.dart';
import '../domain/auth_entities.dart';
import '../domain/usecases/login.dart';
import '../domain/usecases/logout.dart';

/// Keadaan sesi login.
///
/// Sesi adalah state seluruh aplikasi (router, beranda, absen, profil…),
/// jadi fitur lain memakainya lewat `lib/app/providers.dart`.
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
    Api.onAdminForbidden = _onAdminForbidden;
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

    final repository = ref.read(authRepositoryProvider);
    final timer = Stopwatch()..start();
    SessionState result = const SessionState(status: SessionStatus.loggedOut);

    _setStep(StartupStep.checkingSession);
    if ((await repository.hasSavedSession()).valueOrNull ?? false) {
      _setStep(StartupStep.loadingProfile);
      // Profil gagal dimuat dan tidak ada cache → login ulang.
      if (await repository.me() case Ok(value: final user)) {
        result = SessionState(status: SessionStatus.loggedIn, user: user);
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

  /// Masuk (lihat [Login]). Bila berhasil, router otomatis pindah ke beranda.
  Future<Result<AppUser>> login(String login, String password) async {
    final result = await Login(ref.read(authRepositoryProvider))(
      login: login,
      password: password,
    );
    if (result case Ok(value: final user)) {
      state = SessionState(status: SessionStatus.loggedIn, user: user);
    }
    return result;
  }

  /// Muat ulang profil & kemampuan dari server.
  /// Melempar Failure bila gagal (pemanggil boleh mengabaikannya).
  Future<void> refreshUser() async {
    final user = (await ref.read(authRepositoryProvider).me()).valueOrThrow;
    state = SessionState(status: SessionStatus.loggedIn, user: user);
  }

  /// Panel admin dibalas 403. Bila peran admin dicabut di web, /me kini
  /// mengirim admin = null: beranda menyembunyikan panel dan router menutup
  /// layar /admin/* (lihat router.dart). Tidak logout. Beberapa 403
  /// bersamaan cukup memuat /me sekali.
  Future<void>? _adminCheck;
  void _onAdminForbidden() {
    if (state.status != SessionStatus.loggedIn) return;
    _adminCheck ??= refreshUser()
        .catchError((_) {})
        .whenComplete(() => _adminCheck = null);
  }

  /// Logout ditolak bila masih ada absen belum terkirim (AUTH-11).
  /// Mengembalikan jumlah absen tertunda; 0 berarti logout berhasil.
  ///
  /// Antrean absen milik fitur absensi, jadi jumlahnya diambil lewat
  /// lib/app/providers.dart (import melingkar dengan file itu disengaja dan
  /// aman: provider baru dibaca saat dipakai).
  Future<int> logout() async {
    final unsent = await Logout(
      ref.read(authRepositoryProvider),
      unsentCount: ref.read(unsentAttendanceCountProvider),
      beforeLogout: ref.read(unregisterPushTokenProvider),
    )(state.user?.id);
    if (unsent > 0) return unsent;
    state = const SessionState(status: SessionStatus.loggedOut);
    return 0;
  }

  Future<void> _onExpired() async {
    final userId = (await ref.read(authRepositoryProvider).lastUserId()).valueOrNull;
    final unsent = userId == null ? 0 : await ref.read(unsentAttendanceCountProvider)(userId);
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
