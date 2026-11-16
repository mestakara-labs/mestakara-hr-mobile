import '../../../core/domain/result.dart';
import 'schedule_entities.dart';

/// Kontrak data jadwal shift (SCH-01). Implementasi:
/// data/schedule_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class ScheduleRepository {
  /// GET /mobile/schedules?from=yyyy-MM-dd&to=yyyy-MM-dd
  ///
  /// Saat offline, jawaban terakhir yang tersimpan di HP dipakai (SYNC-06).
  Future<Result<ScheduleRange>> range(DateTime from, DateTime to);

  /// Jadwal satu hari (dipakai layar absen bawahan untuk jendela absen).
  /// Ok(null) jika tanggal itu tidak punya jadwal.
  Future<Result<ScheduleDay?>> day(DateTime date);
}
