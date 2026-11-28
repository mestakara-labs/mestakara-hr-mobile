import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../../../core/formatters.dart';
import '../domain/admin_entities.dart';
import '../domain/admin_repository.dart';
import 'admin_remote_data_source.dart';

/// Rangkaian dependensi panel admin (DI lewat Riverpod).
/// Di tes, ganti dengan `adminRepositoryProvider.overrideWithValue(...)`.
final adminRemoteDataSourceProvider = Provider(
  (ref) => AdminRemoteDataSource(ref.watch(dioProvider)),
);

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepositoryImpl(ref.watch(adminRemoteDataSourceProvider)),
);

class AdminRepositoryImpl implements AdminRepository {
  const AdminRepositoryImpl(this._remote);

  final AdminRemoteDataSource _remote;

  @override
  Future<Result<AdminOverview>> overview({DateTime? date}) =>
      guard(() => _remote.overview(date: date));

  @override
  Future<Result<ClockCandidates>> clockCandidates({
    required String clockType,
    String status = 'pending',
    String? search,
  }) => guard(
    () => _remote.clockCandidates(clockType: clockType, status: status, search: search),
  );

  @override
  Future<Result<AdminClockResult>> clock(AdminClockSubmission submission) =>
      guard(() => _remote.clock(submission));

  @override
  Future<Result<Paged<AttendanceRecord>>> attendanceRecords({
    required DateTime date,
    AttendanceFilter filter = AttendanceFilter.all,
    String? search,
    int page = 1,
  }) => guard(
    () => _remote.attendanceRecords(date: date, filter: filter, search: search, page: page),
  );

  @override
  Future<Result<AttendanceRecapSummary>> attendanceRecap(DateTime from, DateTime to) =>
      guard(() => _remote.attendanceRecap(from, to));

  @override
  Future<Result<EmployeeAttendance>> employeeAttendance(
    String employeeId,
    DateTime from,
    DateTime to,
  ) => guard(() => _remote.employeeAttendance(employeeId, from, to));

  @override
  Future<Result<Paged<LeaveApproval>>> leaveRequests({required String status}) =>
      guard(() => _remote.leaveRequests(status: status));

  @override
  Future<Result<AdminBulkResult>> verifyLeaves(List<String> ids) =>
      guard(() => _remote.verifyLeaves(ids));

  @override
  Future<Result<AdminBulkResult>> rejectLeaves(List<String> ids, RejectInput reject) =>
      guard(() => _remote.rejectLeaves(ids, reject));

  @override
  Future<Result<Paged<OvertimeApproval>>> overtimeRequests({required String status}) =>
      guard(() => _remote.overtimeRequests(status: status));

  @override
  Future<Result<OvertimeApproval>> overtimeRequest(String id) =>
      guard(() => _remote.overtimeRequest(id));

  @override
  Future<Result<OvertimeEstimate>> calculateOvertime(String id, String start, String end) =>
      guard(() => _remote.calculateOvertime(id, start, end));

  @override
  Future<Result<void>> approveOvertime(String id, OvertimeDecision decision) =>
      guard(() => _remote.approveOvertime(id, decision));

  @override
  Future<Result<AdminBulkResult>> approveOvertimes(List<String> ids) =>
      guard(() => _remote.approveOvertimes(ids));

  @override
  Future<Result<AdminBulkResult>> rejectOvertimes(List<String> ids, RejectInput reject) =>
      guard(() => _remote.rejectOvertimes(ids, reject));

  @override
  Future<Result<OvertimeRecapSummary>> overtimeRecap(DateTime from, DateTime to) =>
      guard(() => _remote.overtimeRecap(from, to));

  @override
  Future<Result<PayrollRecap>> payrollRecap(DateTime month) =>
      guard(() => _remote.payrollRecap(month));

  @override
  Future<Result<DownloadedFile>> download(AdminDownload what) => guard(() {
    String d(DateTime t) => Fmt.apiDate(t);
    return switch (what) {
      AttendanceRecapDownload(:final from, :final to) => _remote.download(
        'attendance-records/export',
        query: {'date_from': d(from), 'date_to': d(to)},
        fallbackName: 'Rekap Daftar Hadir ${d(from)} sd ${d(to)}.xlsx',
      ),
      OvertimeRecapDownload(:final from, :final to) => _remote.download(
        'overtime-recap/export',
        query: {'date_from': d(from), 'date_to': d(to), 'format': 'xlsx'},
        fallbackName: 'Rekap Lembur ${d(from)} sd ${d(to)}.xlsx',
      ),
      PayrollPdfDownload(:final month) => _remote.download(
        'payroll-recap/pdf',
        query: {'period': Fmt.apiMonth(month)},
        fallbackName: 'Daftar Upah ${Fmt.apiMonth(month)}.pdf',
      ),
    };
  });
}
