import '../../../core/domain/result.dart';
import 'overtime_entities.dart';

/// Kontrak data lembur. Implementasi: data/overtime_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class OvertimeRepository {
  /// GET /mobile/overtimes?month=2026-10 — [month] = tanggal 1 bulan itu.
  Future<Result<OvertimeMonth>> month(DateTime month);

  /// POST /mobile/overtimes — catat lembur, lalu menunggu persetujuan
  /// atasan (OT-03).
  Future<Result<void>> create(OvertimeSubmission submission);
}
