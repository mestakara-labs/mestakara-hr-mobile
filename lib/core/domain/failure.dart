/// Jenis kegagalan yang boleh sampai ke layar.
///
/// Dibuat HANYA oleh lapisan data (lewat `guard()` di core/data/guard.dart).
/// Notifier cukup menampilkan [message]; jika perlu perlakuan khusus,
/// periksa jenisnya dengan `switch`.
///
/// File ini Dart murni (lapisan domain): tanpa import Flutter, Dio, atau Riverpod.
sealed class Failure implements Exception {
  const Failure(this.message);

  /// Pesan yang sudah ramah pengguna (Bahasa Indonesia).
  final String message;

  @override
  String toString() => message;
}

/// Tidak ada sinyal atau server tidak terjangkau.
final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Tidak ada koneksi internet.']);
}

/// Sesi berakhir (refresh token tidak berlaku). Aplikasi kembali ke login.
final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = 'Sesi berakhir. Silakan masuk kembali.',
  ]);
}

/// Server menolak permintaan, misalnya validasi gagal atau aturan bisnis.
final class ServerFailure extends Failure {
  const ServerFailure(super.message, {this.code, this.statusCode, this.data});

  /// Kode error dari backend, mis. 'device_bound'.
  final String? code;
  final int? statusCode;

  /// Isi `data` dari body error, bila ada (mis. detail validasi).
  final Object? data;
}

/// Isian tidak lolos aturan bisnis sebelum dikirim (dibuat oleh use case).
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Kesalahan yang tidak terduga (bug, data rusak). Detailnya dicatat di log.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'Terjadi kesalahan. Coba lagi.']);
}
