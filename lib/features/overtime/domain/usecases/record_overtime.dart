import '../../../../core/domain/failure.dart';
import '../../../../core/domain/result.dart';
import '../overtime_entities.dart';
import '../overtime_repository.dart';

/// Mencatat lembur setelah lolos aturan form (OT-03).
///
/// Dibuat sebagai use case karena aturan isian dulu tersimpan di State
/// form; di sini aturan itu bisa diuji tanpa widget. Batas jam lembur
/// (OT-04) tetap diputuskan server.
class RecordOvertime {
  const RecordOvertime(this._repository);

  final OvertimeRepository _repository;

  Future<Result<void>> call(OvertimeSubmission submission) async {
    final error = validateOvertimeSubmission(submission);
    if (error != null) return Err(ValidationFailure(error));
    return _repository.create(submission);
  }
}

/// Pesan kesalahan isian, atau null bila boleh dikirim.
String? validateOvertimeSubmission(OvertimeSubmission s) {
  if (s.description.trim().isEmpty) return 'Keterangan wajib diisi.';
  return null;
}
