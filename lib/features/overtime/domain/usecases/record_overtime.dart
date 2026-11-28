import '../../../../core/domain/failure.dart';
import '../../../../core/domain/result.dart';
import '../overtime_entities.dart';
import '../overtime_repository.dart';

/// Mengajukan lembur setelah lolos aturan form (OT-03).
///
/// Batas jam, kelipatan, H+n, dan bentrok tetap diputuskan server.
class RecordOvertime {
  const RecordOvertime(this._repository);

  final OvertimeRepository _repository;

  Future<Result<OvertimeSubmitOutcome>> call(
    OvertimeSubmission submission,
  ) async {
    final error = validateOvertimeSubmission(submission);
    if (error != null) return Err(ValidationFailure(error));
    return _repository.create(submission);
  }
}

/// Pesan kesalahan isian, atau null bila boleh dikirim.
String? validateOvertimeSubmission(OvertimeSubmission s) {
  if (s.employeeIds.isEmpty) return 'Pilih minimal satu karyawan.';
  if (overtimeMinutes(s.startTime, s.endTime) <= 0) {
    return 'Jam selesai harus setelah jam mulai.';
  }
  if (s.description.trim().isEmpty) return 'Keterangan wajib diisi.';
  return null;
}

/// Durasi dalam menit dari "HH:mm" ke "HH:mm"; format salah = 0.
int overtimeMinutes(String start, String end) {
  int? toMin(String t) {
    final p = t.split(':');
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    return h == null || m == null ? null : h * 60 + m;
  }

  final a = toMin(start);
  final b = toMin(end);
  if (a == null || b == null) return 0;
  return b - a;
}
