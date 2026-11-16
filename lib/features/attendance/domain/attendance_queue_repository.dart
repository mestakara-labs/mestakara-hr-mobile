import '../../../core/domain/result.dart';
import 'attendance_entities.dart';

/// Kontrak antrean absen di HP (tabel SQLite `attendance_queue`).
/// Implementasi: data/attendance_queue_repository_impl.dart.
///
/// Aturan penting (PRD 6 Keandalan): absen disimpan di sini SEBELUM dikirim
/// dan baru dihapus SETELAH server mengonfirmasi.
///
/// Dipakai juga oleh fitur absen oleh atasan (kind 'proxy') lewat
/// lib/app/providers.dart.
abstract interface class AttendanceQueueRepository {
  /// Id pengguna terakhir yang login (pemilik antrean), walau tokennya
  /// sudah dihapus (SYNC-08).
  Future<Result<String?>> lastUserId();

  /// Ada sesi (refresh token) di HP? Tanpa sesi antrean tidak dikirim.
  Future<Result<bool>> hasSession();

  /// Semua absen milik [userId], urut dari waktu kejadian (SYNC-03).
  Future<Result<List<QueuedEvent>>> all(String userId);

  /// Simpan absen yang payload-nya sudah jadi (dipakai absen oleh atasan).
  Future<Result<void>> add(QueuedEvent event);

  /// Simpan absen sendiri; payload dirangkai lapisan data.
  Future<Result<void>> addClock(ClockEvent event);

  /// Ganti absen sendiri yang sudah ada (id sama) dengan [event], sebagai
  /// satu langkah: tidak pernah ada saat absen hilang dari antrean.
  Future<Result<void>> replaceClock(ClockEvent event);

  /// Ubah status; waktu percobaan terakhir ikut dicatat.
  Future<Result<void>> setStatus(String id, QueueStatus status, {String? rejectReason});

  /// Hapus absen — HANYA dipanggil setelah server menerima absen.
  Future<Result<void>> remove(String id);
}
