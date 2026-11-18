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
///
/// Aturan mengikuti jenis dari server ([LeaveType]): satuan (hari / hari
/// kerja / jam) dan aturan lampiran.
String? validateLeaveSubmission(LeaveSubmission s) {
  final t = s.leaveType;
  if (s.endDate.isBefore(s.startDate)) {
    return 'Tanggal selesai tidak boleh sebelum tanggal mulai.';
  }
  if (t.isHourly) {
    if (permitHours(s.startTime ?? '', s.endTime ?? '') <= 0) {
      return 'Jam selesai harus setelah jam mulai.';
    }
  } else if (leaveDays(t, s.startDate, s.endDate) == 0) {
    return 'Rentang tanggal tidak berisi hari kerja.';
  }
  if (s.reason.trim().isEmpty) {
    return t.isLeave ? 'Alasan cuti wajib diisi.' : 'Keterangan wajib diisi.';
  }
  if (t.attachmentRequired(leaveDays(t, s.startDate, s.endDate)) &&
      !s.hasAttachment) {
    return t.attachmentHint ?? '${t.name} wajib melampirkan dokumen pendukung.';
  }
  return null;
}

/// Peringatan cuti yang tidak memblokir pengiriman (LEAVE-08): server yang
/// memutuskan. [today] = tanggal hari ini tanpa jam.
///
/// Tidak ada lagi cek "melebihi sisa cuti": Karyawan Casual tidak punya
/// saldo cuti (keputusan pemilik 18 Nov 2026).
List<String> leaveWarnings({
  required LeaveSummary summary,
  required DateTime start,
  required DateTime today,
}) => [
  if (start.difference(today).inDays < summary.minNoticeDays)
    'Pengajuan kurang dari H-${summary.minNoticeDays} sebelum tanggal mulai.',
];

/// Durasi dalam hari sesuai satuan jenis: 'workday' = Senin–Jumat,
/// 'day' = hari kalender, 'hour' = 1 (izin per jam hanya satu tanggal).
int leaveDays(LeaveType type, DateTime start, DateTime end) {
  if (type.isHourly) return 1;
  if (type.unit == 'workday') return countWorkDays(start, end);
  return end.isBefore(start) ? 0 : end.difference(start).inDays + 1;
}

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
