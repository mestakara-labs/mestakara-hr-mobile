import '../../../../core/domain/failure.dart';
import '../../../../core/domain/result.dart';
import '../auth_repository.dart';

/// Keluar dari akun, kecuali masih ada absen belum terkirim (AUTH-11).
///
/// Absen tertunda hanya boleh dikirim oleh akun yang sama (SYNC-08), jadi
/// logout ditahan sampai antrean kosong. Jumlah antrean dioper sebagai
/// fungsi karena antrean absen milik fitur absensi, bukan domain auth.
class Logout {
  const Logout(this._repository, {required this.unsentCount, this.beforeLogout});

  final AuthRepository _repository;

  /// Jumlah absen belum terkirim milik pengguna tersebut.
  final Future<int> Function(String userId) unsentCount;

  /// Dijalankan setelah lolos cek antrean, sebelum token login dicabut
  /// (mis. hapus token push di server). Kegagalannya diabaikan.
  final Future<void> Function()? beforeLogout;

  /// Mengembalikan jumlah absen tertunda; 0 berarti logout berhasil.
  ///
  /// Melempar [Failure] bila token di HP gagal dihapus — sama seperti
  /// sebelumnya, layar tidak pindah ke login dalam keadaan itu.
  Future<int> call(String? userId) async {
    if (userId != null) {
      final unsent = await unsentCount(userId);
      if (unsent > 0) return unsent;
    }
    try {
      await beforeLogout?.call();
    } catch (_) {
      // Abaikan: logout tidak boleh gagal karena langkah tambahan.
    }
    if (await _repository.logout() case Err(:final failure)) throw failure;
    return 0;
  }
}
