import '../../../core/domain/result.dart';
import 'overtime_entities.dart';

/// Kontrak data lembur. Implementasi: data/overtime_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class OvertimeRepository {
  /// GET /mobile/overtimes?month=2026-10 — lembur saya; [month] = tanggal 1.
  Future<Result<OvertimeMonth>> month(DateTime month);

  /// GET /mobile/overtimes/subordinate-proposals?month= — usulan lembur dari
  /// bawahan langsung (baca saja).
  Future<Result<SubordinateProposals>> subordinateProposals(DateTime month);

  /// GET /mobile/overtimes/candidates?date=&start_time=&end_time= — saya +
  /// bawahan yang bisa diajukan. Konflik hanya diperiksa bila jam diisi.
  Future<Result<OvertimeCandidates>> candidates(
    DateTime date, {
    String? startTime,
    String? endTime,
  });

  /// GET /mobile/overtimes/batches/{batchId}
  Future<Result<OvertimeBatch>> batch(String batchId);

  /// POST /mobile/overtimes. Bentrok (422 overtime_conflict) dikembalikan
  /// sebagai [OvertimeConflicted], bukan kegagalan.
  Future<Result<OvertimeSubmitOutcome>> create(OvertimeSubmission submission);
}
