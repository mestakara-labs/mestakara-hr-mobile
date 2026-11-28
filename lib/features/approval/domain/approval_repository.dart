import '../../../core/domain/result.dart';
import 'approval_entities.dart';

/// Kontrak data persetujuan atasan. Implementasi: data/approval_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class ApprovalRepository {
  /// GET /mobile/approvals?status=pending|approved|rejected|all
  Future<Result<ApprovalList>> list(String status);

  /// GET /mobile/approvals/{id}
  Future<Result<ApprovalItem>> detail(String id);

  /// POST /mobile/approvals/{id}/decision dengan keputusan 'approve'.
  /// [note]: catatan opsional untuk karyawan.
  Future<Result<void>> approve(String id, {String? note});

  /// POST /mobile/approvals/{id}/decision dengan keputusan 'reject'.
  /// Penolakan wajib [reason] (APPR-04, lihat usecases/reject_approval.dart).
  Future<Result<void>> reject(
    String id, {
    required String reason,
    String? note,
  });

  /// POST /mobile/approvals/decide-bulk dengan keputusan 'approve', mis.
  /// semua karyawan satu kiriman lembur.
  Future<Result<BulkDecisionResult>> approveAll(List<String> ids);
}
