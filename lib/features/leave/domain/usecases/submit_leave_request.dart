import '../../../../core/domain/failure.dart';
import '../../../../core/domain/result.dart';
import '../leave_entities.dart';
import '../leave_repository.dart';

/// Mengirim pengajuan izin/cuti setelah lolos aturan form (LEAVE-02/03/04).
///
/// Dibuat sebagai use case (bukan langsung repository) karena ada aturan
/// bisnis yang perlu diuji terpisah: validasi isian & hitung hari kerja.
class SubmitLeaveRequest {
  const SubmitLeaveRequest(this._repository);

  final LeaveRepository _repository;

  Future<Result<void>> call(LeaveSubmission submission) async {
    final error = validateLeaveSubmission(submission);
    if (error != null) return Err(ValidationFailure(error));
    return _repository.submit(submission);
  }
}

/// Pesan kesalahan isian, atau null bila boleh dikirim.
String? validateLeaveSubmission(LeaveSubmission s) {
  if (s.endDate.isBefore(s.startDate)) {
    return 'Tanggal selesai tidak boleh sebelum tanggal mulai.';
  }
  if (s.isLeave) {
    if (countWorkDays(s.startDate, s.endDate) == 0) {
      return 'Rentang tanggal tidak berisi hari kerja.';
    }
    if (s.reason.trim().isEmpty) return 'Alasan cuti wajib diisi.';
    return null;
  }

  if (!s.allDay && permitHours(s.startTime ?? '', s.endTime ?? '') <= 0) {
    return 'Jam selesai harus setelah jam mulai.';
  }
  if (s.reason.trim().isEmpty) return 'Keterangan wajib diisi.';
  final days = countWorkDays(s.startDate, s.endDate);
  if (needsDoctorLetter(s.type, allDay: s.allDay, days: days) &&
      !s.hasAttachment) {
    return 'Izin sakit lebih dari 1 hari wajib melampirkan surat keterangan dokter.';
  }
  return null;
}

/// Peringatan cuti yang tidak memblokir pengiriman (LEAVE-08): server yang
/// memutuskan. [today] = tanggal hari ini tanpa jam.
List<String> leaveWarnings({
  required LeaveSummary summary,
  required String type,
  required DateTime start,
  required DateTime end,
  required DateTime today,
}) {
  final days = countWorkDays(start, end);
  return [
    if (start.difference(today).inDays < summary.minNoticeDays)
      'Pengajuan kurang dari H-${summary.minNoticeDays} sebelum tanggal mulai.',
    if (type == 'Cuti Tahunan' && days > summary.annualRemaining)
      'Durasi $days hari melebihi sisa cuti tahunan (${summary.annualRemaining} hari).',
  ];
}

/// Surat dokter wajib untuk izin sakit lebih dari 1 hari (LEAVE-04).
bool needsDoctorLetter(String type, {required bool allDay, required int days}) =>
    type == 'Sakit' && allDay && days > 1;

/// Jumlah hari kerja (Senin–Jumat) dari [start] sampai [end].
/// Server tetap menghitung ulang dari jadwal shift (LEAVE-02).
int countWorkDays(DateTime start, DateTime end) {
  var count = 0;
  for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
    if (d.weekday <= DateTime.friday) count++;
  }
  return count;
}

/// Durasi izin per jam, dibulatkan ke atas. '08:00'–'10:30' → 3.
/// Format jam tidak valid dihitung 0.
int permitHours(String start, String end) {
  int? minutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    return h == null || m == null ? null : h * 60 + m;
  }

  final a = minutes(start);
  final b = minutes(end);
  if (a == null || b == null) return 0;
  return ((b - a) / 60).ceil();
}
