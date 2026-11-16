import '../../../../core/domain/failure.dart';
import '../../../../core/domain/result.dart';
import '../approval_repository.dart';

/// Menolak pengajuan bawahan (APPR-04).
///
/// Dibuat sebagai use case karena ada aturan bisnis: alasan penolakan
/// wajib diisi (alasan dikirim ke karyawan).
class RejectApproval {
  const RejectApproval(this._repository);

  final ApprovalRepository _repository;

  Future<Result<void>> call(
    String id, {
    required String reason,
    String? note,
  }) async {
    if (reason.trim().isEmpty) {
      return const Err(ValidationFailure('Alasan penolakan wajib diisi.'));
    }
    return _repository.reject(id, reason: reason, note: note);
  }
}
