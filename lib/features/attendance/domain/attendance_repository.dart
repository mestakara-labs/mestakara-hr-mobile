import '../../../core/domain/result.dart';
import 'attendance_entities.dart';

/// Kontrak data absen di server. Implementasi:
/// data/attendance_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class AttendanceRepository {
  /// Shift hari ini dari GET /mobile/today (atau cache saat offline).
  /// null = hari ini libur / tidak ada jadwal.
  Future<Result<ShiftInfo?>> todayShift();

  /// GET /mobile/attendance-history?month=2026-10 (HIST-01), cache saat offline.
  Future<Result<HistoryMonth>> history(String month);

  /// GET /mobile/attendance-history/2026-10-28
  Future<Result<HistoryDetail>> historyDetail(String date);

  /// Kirim absen dari antrean HP apa adanya (payload tersimpan).
  ///
  /// [kind] menentukan endpoint: [queueKindSelf] →
  /// POST /mobile/attendance-events, [queueKindProxy] →
  /// POST /mobile/subordinate-attendance-events.
  /// Berhasil = jawaban server per absen (diterima/ditolak).
  /// Gagal (tidak ada sinyal, server error) = [Err]; antrean tidak berubah.
  Future<Result<List<SyncResult>>> sendEvents(String kind, List<QueuedEvent> events);
}
