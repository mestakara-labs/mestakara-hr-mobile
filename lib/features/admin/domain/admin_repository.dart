import '../../../core/domain/result.dart';
import 'admin_entities.dart';

/// Kontrak data panel admin (/mobile/admin/*).
/// Implementasi: data/admin_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class AdminRepository {
  /// GET overview — beranda panel & kehadiran per sub unit.
  Future<Result<AdminOverview>> overview({DateTime? date});

  /// GET clock-candidates — calon "Absenkan Karyawan".
  Future<Result<ClockCandidates>> clockCandidates({
    required String clockType,
    String status = 'pending',
    String? search,
  });

  /// POST clock — absen oleh admin (waktu = sekarang, GPS admin).
  Future<Result<AdminClockResult>> clock(AdminClockSubmission submission);

  /// GET attendance-records — Data Absensi satu tanggal.
  Future<Result<Paged<AttendanceRecord>>> attendanceRecords({
    required DateTime date,
    AttendanceFilter filter = AttendanceFilter.all,
    String? search,
    int page = 1,
  });

  /// GET attendance-records/summary — Rekap Absensi periode.
  Future<Result<AttendanceRecapSummary>> attendanceRecap(DateTime from, DateTime to);

  /// GET employees/{id}/attendance-records — Detail Absensi Karyawan.
  Future<Result<EmployeeAttendance>> employeeAttendance(
    String employeeId,
    DateTime from,
    DateTime to,
  );

  /// GET leave-requests — Approval Izin.
  Future<Result<Paged<LeaveApproval>>> leaveRequests({required String status});

  Future<Result<AdminBulkResult>> verifyLeaves(List<String> ids);

  Future<Result<AdminBulkResult>> rejectLeaves(List<String> ids, RejectInput reject);

  /// GET overtime-requests — Approval Lembur.
  Future<Result<Paged<OvertimeApproval>>> overtimeRequests({required String status});

  /// GET overtime-requests/{id} — detail + rincian hitung upah.
  Future<Result<OvertimeApproval>> overtimeRequest(String id);

  /// POST overtime-requests/{id}/calculate — hitung tanpa menyimpan.
  Future<Result<OvertimeEstimate>> calculateOvertime(String id, String start, String end);

  /// POST overtime-requests/{id}/approve.
  Future<Result<void>> approveOvertime(String id, OvertimeDecision decision);

  Future<Result<AdminBulkResult>> approveOvertimes(List<String> ids);

  Future<Result<AdminBulkResult>> rejectOvertimes(List<String> ids, RejectInput reject);

  /// GET overtime-recap/summary — Rekap Lembur periode.
  Future<Result<OvertimeRecapSummary>> overtimeRecap(DateTime from, DateTime to);

  /// GET payroll-recap — Rekap Upah (dicatat di log audit).
  Future<Result<PayrollRecap>> payrollRecap(DateTime month);

  /// Unduh file rekap (xlsx/pdf) ke folder privat aplikasi.
  Future<Result<DownloadedFile>> download(AdminDownload what);
}

/// Jenis unduhan rekap.
sealed class AdminDownload {
  const AdminDownload();
}

/// Rekap Daftar Hadir (xlsx) rentang tanggal.
final class AttendanceRecapDownload extends AdminDownload {
  const AttendanceRecapDownload(this.from, this.to);
  final DateTime from;
  final DateTime to;
}

/// Rekap Lembur (xlsx) rentang tanggal.
final class OvertimeRecapDownload extends AdminDownload {
  const OvertimeRecapDownload(this.from, this.to);
  final DateTime from;
  final DateTime to;
}

/// Daftar Upah (pdf) satu periode.
final class PayrollPdfDownload extends AdminDownload {
  const PayrollPdfDownload(this.month);
  final DateTime month;
}
