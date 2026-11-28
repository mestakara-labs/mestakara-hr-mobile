import 'package:dio/dio.dart';

import '../../../core/data/file_download.dart';
import '../../../core/formatters.dart';
import '../domain/admin_entities.dart';
import 'admin_mapper.dart';
import 'admin_web_mapper.dart';

/// Panggilan API panel admin (/mobile/admin/*).
///
/// Endpoint khusus aplikasi berbentuk { data, meta? }; endpoint web yang
/// dipakai ulang berbentuk { success, message, data, meta? } — keduanya
/// dibaca dari field `data`. Boleh melempar exception; diterjemahkan
/// menjadi Failure oleh [AdminRepositoryImpl].
class AdminRemoteDataSource {
  const AdminRemoteDataSource(this._dio);

  final Dio _dio;

  static const _base = '/mobile/admin';

  /// GET /mobile/admin/overview?date=
  Future<AdminOverview> overview({DateTime? date}) async {
    final res = await _dio.get(
      '$_base/overview',
      queryParameters: {if (date != null) 'date': Fmt.apiDate(date)},
    );
    return adminOverviewFromJson(res.data['data']);
  }

  /// GET /mobile/admin/clock-candidates
  Future<ClockCandidates> clockCandidates({
    required String clockType,
    String status = 'pending',
    String? search,
    int page = 1,
  }) async {
    final res = await _dio.get(
      '$_base/clock-candidates',
      queryParameters: {
        'clock_type': clockType,
        'status': status,
        if (search != null && search.isNotEmpty) 'search': search,
        'page': page,
        'per_page': 50,
      },
    );
    return clockCandidatesFromJson(
      Map<String, dynamic>.from(res.data['data']),
      res.data['meta'] as Map?,
    );
  }

  /// POST /mobile/admin/clock — waktu = saat server menerima.
  Future<AdminClockResult> clock(AdminClockSubmission s) async {
    final res = await _dio.post('$_base/clock', data: adminClockToJson(s));
    return adminClockResultFromJson(res.data['data']);
  }

  /// GET /mobile/admin/payroll-recap?period=YYYY-MM (dicatat di log audit).
  Future<PayrollRecap> payrollRecap(DateTime month) async {
    final res = await _dio.get(
      '$_base/payroll-recap',
      queryParameters: {'period': Fmt.apiMonth(month)},
    );
    return payrollRecapFromJson(res.data['data']);
  }

  // -------------------------------------------------------------------------
  // Endpoint web yang dipakai ulang ({ success, message, data }).
  // -------------------------------------------------------------------------

  Map _data(Response res) => res.data['data'] as Map;

  /// GET attendance-records — satu tanggal, dengan chip filter & cari.
  Future<Paged<AttendanceRecord>> attendanceRecords({
    required DateTime date,
    AttendanceFilter filter = AttendanceFilter.all,
    String? search,
    int page = 1,
  }) async {
    final day = Fmt.apiDate(date);
    final res = await _dio.get(
      '$_base/attendance-records',
      queryParameters: {
        'date_from': day,
        'date_to': day,
        ...attendanceFilterQuery(filter),
        if (search != null && search.isNotEmpty) 'search': search,
        'sort': 'employee',
        'page': page,
        'per_page': 50,
      },
    );
    return pagedFromJson(_data(res), attendanceRecordFromJson);
  }

  /// GET attendance-records/summary — rekap per periode.
  Future<AttendanceRecapSummary> attendanceRecap(DateTime from, DateTime to) async {
    final res = await _dio.get(
      '$_base/attendance-records/summary',
      queryParameters: {'date_from': Fmt.apiDate(from), 'date_to': Fmt.apiDate(to)},
    );
    return attendanceRecapFromJson(_data(res));
  }

  /// GET employees/{id}/attendance-records?date_from&date_to (maks 92 hari).
  Future<EmployeeAttendance> employeeAttendance(
    String employeeId,
    DateTime from,
    DateTime to,
  ) async {
    final res = await _dio.get(
      '$_base/employees/$employeeId/attendance-records',
      queryParameters: {'date_from': Fmt.apiDate(from), 'date_to': Fmt.apiDate(to)},
    );
    return employeeAttendanceFromJson(_data(res));
  }

  /// GET leave-requests?status=pending_hr|approved|rejected
  Future<Paged<LeaveApproval>> leaveRequests({
    required String status,
    int page = 1,
  }) async {
    final res = await _dio.get(
      '$_base/leave-requests',
      queryParameters: {
        'status': status,
        'type': 'permit,leave,field_duty',
        'page': page,
        'per_page': 50,
      },
    );
    return pagedFromJson(_data(res), leaveApprovalFromJson);
  }

  /// POST leave-requests/verify-bulk { ids }
  Future<AdminBulkResult> verifyLeaves(List<String> ids) async {
    final res = await _dio.post('$_base/leave-requests/verify-bulk', data: {'ids': ids});
    return adminBulkFromJson(_data(res), 'verified');
  }

  /// POST leave-requests/reject-bulk { ids, reason_code, reason }
  Future<AdminBulkResult> rejectLeaves(List<String> ids, RejectInput r) async {
    final res = await _dio.post(
      '$_base/leave-requests/reject-bulk',
      data: rejectToJson(r, ids: ids),
    );
    return adminBulkFromJson(_data(res), 'rejected');
  }

  /// GET overtime-requests?status=pending_hr|approved|rejected
  Future<Paged<OvertimeApproval>> overtimeRequests({
    required String status,
    int page = 1,
  }) async {
    final res = await _dio.get(
      '$_base/overtime-requests',
      queryParameters: {
        'status': status,
        'sort': '-date',
        'page': page,
        'per_page': 100,
      },
    );
    return pagedFromJson(_data(res), overtimeApprovalFromJson);
  }

  /// GET overtime-requests/{id} — dengan rincian hitung upah.
  Future<OvertimeApproval> overtimeRequest(String id) async {
    final res = await _dio.get('$_base/overtime-requests/$id');
    return overtimeApprovalFromJson(_data(res));
  }

  /// POST overtime-requests/{id}/calculate { start, end } — tanpa menyimpan.
  Future<OvertimeEstimate> calculateOvertime(String id, String start, String end) async {
    final res = await _dio.post(
      '$_base/overtime-requests/$id/calculate',
      data: {'start': start, 'end': end},
    );
    return overtimeEstimateFromJson(_data(res));
  }

  /// POST overtime-requests/{id}/approve (jam/uraian berbeda = penyesuaian).
  Future<void> approveOvertime(String id, OvertimeDecision d) async {
    await _dio.post(
      '$_base/overtime-requests/$id/approve',
      data: overtimeDecisionToJson(d),
    );
  }

  /// POST overtime-requests/approve-bulk { ids } — sesuai jam diajukan.
  Future<AdminBulkResult> approveOvertimes(List<String> ids) async {
    final res = await _dio.post('$_base/overtime-requests/approve-bulk', data: {'ids': ids});
    return adminBulkFromJson(_data(res), 'approved');
  }

  /// POST overtime-requests/reject-bulk { ids, reason_code, reason }
  Future<AdminBulkResult> rejectOvertimes(List<String> ids, RejectInput r) async {
    final res = await _dio.post(
      '$_base/overtime-requests/reject-bulk',
      data: rejectToJson(r, ids: ids),
    );
    return adminBulkFromJson(_data(res), 'rejected');
  }

  /// GET overtime-recap/summary?date_from&date_to (tanpa parameter month).
  Future<OvertimeRecapSummary> overtimeRecap(DateTime from, DateTime to) async {
    final res = await _dio.get(
      '$_base/overtime-recap/summary',
      queryParameters: {'date_from': Fmt.apiDate(from), 'date_to': Fmt.apiDate(to)},
    );
    return overtimeRecapFromJson(_data(res));
  }

  /// Unduh file (xlsx/pdf) dari [path] di bawah /mobile/admin.
  Future<DownloadedFile> download(
    String path, {
    Map<String, dynamic>? query,
    required String fallbackName,
  }) async {
    final f = await downloadToAppDir(
      _dio,
      '$_base/$path',
      query: query,
      fallbackName: fallbackName,
    );
    return DownloadedFile(path: f.path, name: f.name);
  }
}
