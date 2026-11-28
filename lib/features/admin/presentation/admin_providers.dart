import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../core/domain/result.dart';
import '../data/admin_repository_impl.dart';
import '../domain/admin_entities.dart';
import '../domain/admin_repository.dart';

/// State panel admin. Kegagalan muncul sebagai AsyncValue.error berisi
/// Failure (ditampilkan oleh AsyncView).

AdminRepository _repo(Ref ref) => ref.watch(adminRepositoryProvider);

/// Ringkasan panel; kunci = tanggal (null = hari ini).
final adminOverviewProvider = FutureProvider.autoDispose
    .family<AdminOverview, DateTime?>(
      (ref, date) async => (await _repo(ref).overview(date: date)).valueOrThrow,
    );

typedef AttendanceQuery = ({
  DateTime date,
  AttendanceFilter filter,
  String search,
});

/// Data Absensi satu tanggal (halaman pertama, 50 baris).
final attendanceRecordsProvider = FutureProvider.autoDispose
    .family<Paged<AttendanceRecord>, AttendanceQuery>(
      (ref, q) async => (await _repo(ref).attendanceRecords(
        date: q.date,
        filter: q.filter,
        search: q.search,
      )).valueOrThrow,
    );

typedef DateRange = ({DateTime from, DateTime to});

/// Rentang satu bulan penuh dari tanggal 1 [month].
DateRange monthRange(DateTime month) => (
  from: DateTime(month.year, month.month, 1),
  to: DateTime(month.year, month.month + 1, 0),
);

/// Rekap Absensi periode.
final attendanceRecapProvider = FutureProvider.autoDispose
    .family<AttendanceRecapSummary, DateRange>(
      (ref, r) async =>
          (await _repo(ref).attendanceRecap(r.from, r.to)).valueOrThrow,
    );

/// Detail Absensi satu karyawan satu bulan.
final employeeAttendanceProvider = FutureProvider.autoDispose
    .family<EmployeeAttendance, ({String employeeId, DateTime month})>(
      (ref, q) async {
        final r = monthRange(q.month);
        return (await _repo(ref).employeeAttendance(q.employeeId, r.from, r.to))
            .valueOrThrow;
      },
    );

typedef ClockCandidatesQuery = ({
  String clockType,
  String status,
  String search,
});

/// Calon "Absenkan Karyawan".
final clockCandidatesProvider = FutureProvider.autoDispose
    .family<ClockCandidates, ClockCandidatesQuery>(
      (ref, q) async => (await _repo(ref).clockCandidates(
        clockType: q.clockType,
        status: q.status,
        search: q.search,
      )).valueOrThrow,
    );

/// Approval Izin per status (pending_hr | approved | rejected).
final leaveApprovalsProvider = FutureProvider.autoDispose
    .family<Paged<LeaveApproval>, String>(
      (ref, status) async =>
          (await _repo(ref).leaveRequests(status: status)).valueOrThrow,
    );

/// Approval Lembur per status.
final overtimeApprovalsProvider = FutureProvider.autoDispose
    .family<Paged<OvertimeApproval>, String>(
      (ref, status) async =>
          (await _repo(ref).overtimeRequests(status: status)).valueOrThrow,
    );

/// Detail satu pengajuan lembur (dengan rincian hitung upah).
final overtimeApprovalDetailProvider = FutureProvider.autoDispose
    .family<OvertimeApproval, String>(
      (ref, id) async => (await _repo(ref).overtimeRequest(id)).valueOrThrow,
    );

/// Rekap Lembur periode.
final overtimeRecapProvider = FutureProvider.autoDispose
    .family<OvertimeRecapSummary, DateRange>(
      (ref, r) async =>
          (await _repo(ref).overtimeRecap(r.from, r.to)).valueOrThrow,
    );

/// Rekap Upah per periode (tanggal 1 bulan itu).
final payrollRecapProvider = FutureProvider.autoDispose
    .family<PayrollRecap, DateTime>(
      (ref, month) async =>
          (await _repo(ref).payrollRecap(month)).valueOrThrow,
    );

/// Aksi panel admin. Setelah berhasil, data terkait dimuat ulang.
final adminActionsProvider = Provider(AdminActions.new);

class AdminActions {
  AdminActions(this._ref);

  final Ref _ref;

  AdminRepository get _r => _ref.read(adminRepositoryProvider);

  Future<Result<T>> _then<T>(Future<Result<T>> call, List<ProviderOrFamily> reload) async {
    final result = await call;
    if (result is Ok) {
      for (final p in reload) {
        _ref.invalidate(p);
      }
    }
    return result;
  }

  /// Absenkan karyawan (waktu = saat server menerima).
  Future<Result<AdminClockResult>> clock(AdminClockSubmission s) => _then(
    _r.clock(s),
    [clockCandidatesProvider, adminOverviewProvider, attendanceRecordsProvider],
  );

  Future<Result<AdminBulkResult>> verifyLeaves(List<String> ids) =>
      _then(_r.verifyLeaves(ids), [leaveApprovalsProvider, adminOverviewProvider]);

  Future<Result<AdminBulkResult>> rejectLeaves(List<String> ids, RejectInput r) =>
      _then(_r.rejectLeaves(ids, r), [leaveApprovalsProvider, adminOverviewProvider]);

  Future<Result<void>> approveOvertime(String id, OvertimeDecision d) => _then(
    _r.approveOvertime(id, d),
    [overtimeApprovalsProvider, overtimeApprovalDetailProvider, adminOverviewProvider],
  );

  Future<Result<AdminBulkResult>> approveOvertimes(List<String> ids) => _then(
    _r.approveOvertimes(ids),
    [overtimeApprovalsProvider, overtimeApprovalDetailProvider, adminOverviewProvider],
  );

  Future<Result<AdminBulkResult>> rejectOvertimes(List<String> ids, RejectInput r) => _then(
    _r.rejectOvertimes(ids, r),
    [overtimeApprovalsProvider, overtimeApprovalDetailProvider, adminOverviewProvider],
  );

  /// Hitung ulang lembur tanpa menyimpan (layar Sesuaikan).
  Future<Result<OvertimeEstimate>> calculate(String id, String start, String end) =>
      _r.calculateOvertime(id, start, end);

  /// Unduh file rekap ke folder privat aplikasi.
  Future<Result<DownloadedFile>> download(AdminDownload what) => _r.download(what);
}
