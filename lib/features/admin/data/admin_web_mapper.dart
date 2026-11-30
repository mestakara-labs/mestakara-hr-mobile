import '../../../core/formatters.dart';
import '../domain/admin_entities.dart';

/// JSON endpoint web /mobile/admin/* → entity panel admin.
///
/// Bentuk sukses web: { success, message, data }; daftar berhalaman:
/// data = { items, meta: { current_page, per_page, total, last_page } }.
/// Angka bisa datang sebagai float (mis. 3.0), jadi selalu dibaca lewat num.

int _i(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
int? _iN(Object? v) => v == null ? null : _i(v);
num _n(Object? v) => v is num ? v : num.tryParse('$v') ?? 0;
num? _nN(Object? v) => v == null ? null : _n(v);
String? _s(Object? v) => v?.toString();
Map _m(Object? v) => v is Map ? v : const {};

Paged<T> pagedFromJson<T>(Map data, T Function(Map) item) {
  final meta = _m(data['meta']);
  final items = [for (final e in (data['items'] as List? ?? const [])) item(e as Map)];
  return Paged(
    items: items,
    page: meta['current_page'] == null ? 1 : _i(meta['current_page']),
    lastPage: meta['last_page'] == null ? 1 : _i(meta['last_page']),
    total: meta['total'] == null ? items.length : _i(meta['total']),
  );
}

AdminEmployee adminEmployeeFromJson(Map j) => AdminEmployee(
  id: '${j['id']}',
  name: j['name'] ?? '',
  nik: _s(j['nik']),
  employmentStatus: _s(j['employment_status']),
  positionTitle: _s(j['position_title']),
  subUnitName: _s(_m(j['sub_unit'])['name']),
  workGroupName: _s(j['work_group_name']),
);

ClockNote? _note(Object? clock) {
  final n = _m(clock)['note'];
  if (n is! Map) return null;
  return ClockNote(code: '${n['code']}', minutes: _i(n['minutes']), label: n['label'] ?? '');
}

AttendanceRecord attendanceRecordFromJson(Map j) {
  final by = j['recorded_by'];
  return AttendanceRecord(
    id: '${j['id']}',
    employee: j['employee'] is Map ? adminEmployeeFromJson(j['employee']) : null,
    date: parseDate(j['date']) ?? DateTime.now(),
    attendanceCode: _s(j['attendance_code']),
    shiftName: _s(_m(j['shift'])['name']),
    clockIn: _s(_m(j['clock_in'])['time']),
    clockInNote: _note(j['clock_in']),
    clockOut: _s(_m(j['clock_out'])['time']),
    clockOutNote: _note(j['clock_out']),
    flags: [for (final f in (j['flags'] as List? ?? const [])) '$f'],
    recordedByType: by is Map ? _s(by['type']) : null,
    recordedByName: by is Map ? _s(by['name']) : null,
  );
}

/// Query daftar absensi untuk chip filter.
Map<String, dynamic> attendanceFilterQuery(AttendanceFilter f) => switch (f) {
  AttendanceFilter.all => const {},
  AttendanceFilter.late => const {'clock_in_note': 'late'},
  AttendanceFilter.absent => const {'clock_in_note': 'absent'},
  AttendanceFilter.outsideArea => const {'flags': 'outside_area'},
  AttendanceFilter.bySupervisor => const {'flags': 'by_supervisor'},
};

AttendanceRecapSummary attendanceRecapFromJson(Map j) {
  final att = _m(j['attendance']);
  final abs = _m(j['absence']);
  return AttendanceRecapSummary(
    attendanceRate: _n(att['rate']),
    presentDays: _i(att['present_days']),
    scheduledDays: _i(att['scheduled_days']),
    permit: _i(abs['permit']),
    sick: _i(abs['sick']),
    leave: _i(abs['leave']),
    withoutNotice: _i(abs['without_notice']),
    bySubUnit: [
      for (final u in (j['by_sub_unit'] as List? ?? const []))
        SubUnitAttendanceRecap(
          name: u['name'] ?? '-',
          employees: _i(u['employees']),
          attendanceRate: _n(u['attendance_rate']),
          permit: _i(u['permit']),
          sick: _i(u['sick']),
          withoutNotice: _i(u['without_notice']),
        ),
    ],
  );
}

EmployeeAttendance employeeAttendanceFromJson(Map j) {
  final s = _m(j['summary']);
  return EmployeeAttendance(
    workDays: _i(s['work_days']),
    present: _i(s['present']),
    late: _i(s['late']),
    outsideArea: _i(s['outside_area']),
    permitSickLeave: _i(s['permit_sick_leave']),
    absent: _i(s['absent']),
    overtimeMinutes: _i(s['overtime_minutes']),
    items: [for (final e in (j['items'] as List? ?? const [])) attendanceRecordFromJson(e as Map)],
  );
}

LeaveApproval leaveApprovalFromJson(Map j) {
  final range = _m(j['date_range']);
  final time = j['time_range'];
  final sup = j['supervisor'];
  return LeaveApproval(
    id: '${j['id']}',
    number: _s(j['number']),
    type: j['type'] ?? 'permit',
    employee: adminEmployeeFromJson(_m(j['employee'])),
    summary: j['summary'] ?? '',
    start: parseDate(range['start']) ?? DateTime.now(),
    end: parseDate(range['end']) ?? parseDate(range['start']) ?? DateTime.now(),
    timeStart: time is Map ? _s(time['start']) : null,
    timeEnd: time is Map ? _s(time['end']) : null,
    submittedAt: parseDate(j['submitted_at']),
    supervisorName: sup is Map ? _s(sup['name']) : null,
    supervisorDecision: sup is Map ? _s(sup['decision']) : null,
    supervisorDecidedAt: sup is Map ? parseDate(sup['decided_at']) : null,
    attachmentsCount: _i(j['attachments_count']),
    attachmentLabel: _s(j['attachment_label']),
    status: j['status'] ?? '',
  );
}

OvertimeRange? _range(Object? r) => r is Map
    ? OvertimeRange(start: '${r['start']}', end: '${r['end']}', minutes: _i(r['duration_minutes']))
    : null;

OvertimeCalc? overtimeCalcFromJson(Object? c) {
  if (c is! Map) return null;
  final first = _m(c['first_hour']);
  final next = _m(c['next_hours']);
  return OvertimeCalc(
    baseSalary: _iN(c['base_salary']),
    hourlyDivisor: _n(c['hourly_divisor']),
    hourlyRate: _iN(c['hourly_rate']),
    firstHours: _n(first['hours']),
    firstMultiplier: _n(first['multiplier']),
    firstAmount: _iN(first['amount']),
    nextHours: _n(next['hours']),
    nextMultiplier: _n(next['multiplier']),
    nextAmount: _iN(next['amount']),
    total: _iN(c['total']),
  );
}

OvertimeApproval overtimeApprovalFromJson(Map j) {
  final by = j['submitted_by'];
  final sup = j['supervisor'];
  return OvertimeApproval(
    id: '${j['id']}',
    number: _s(j['number']),
    employee: adminEmployeeFromJson(_m(j['employee'])),
    date: parseDate(j['date']) ?? DateTime.now(),
    requested: _range(j['requested']) ?? const OvertimeRange(start: '', end: '', minutes: 0),
    approved: _range(j['approved']),
    clockOutAt: _s(j['clock_out_at']),
    shiftName: _s(_m(j['shift'])['name']),
    hourlyRate: _iN(j['hourly_rate']),
    requestedCost: _iN(j['requested_cost']),
    approvedCost: _iN(j['approved_cost']),
    reason: _s(j['reason']),
    approvedDescription: _s(j['approved_description']),
    batchId: '${j['batch_id'] ?? j['id']}',
    submittedByName: by is Map ? _s(by['name']) : null,
    submittedByTitle: by is Map ? _s(by['position_title']) : null,
    supervisorName: sup is Map ? _s(sup['name']) : null,
    supervisorDecidedAt: sup is Map ? parseDate(sup['decided_at']) : null,
    status: j['status'] ?? '',
    isAdjusted: j['is_adjusted'] == true,
    calcRequested: overtimeCalcFromJson(_m(j['calculation'])['requested']),
    adjustmentReason: _s(_m(j['adjustment'])['reason']),
  );
}

OvertimeEstimate overtimeEstimateFromJson(Map j) => OvertimeEstimate(
  minutes: _i(j['duration_minutes']),
  cost: _iN(j['cost']),
  costDifference: _iN(j['cost_difference']),
  calc: overtimeCalcFromJson(j['calculation']),
);

Map<String, dynamic> overtimeDecisionToJson(OvertimeDecision d) => {
  if (d.start != null) 'start': d.start,
  if (d.end != null) 'end': d.end,
  if (d.description != null) 'description': d.description,
  if (d.adjustmentReason != null) 'adjustment_reason': d.adjustmentReason,
  if (d.noteForEmployee != null) 'note_for_employee': d.noteForEmployee,
};

Map<String, dynamic> rejectToJson(RejectInput r, {List<String>? ids}) => {
  'ids': ?ids,
  'reason_code': r.code,
  'reason': r.reason,
  if (r.noteForEmployee != null) 'note_for_employee': r.noteForEmployee,
};

/// Hasil bulk; kunci berhasil berbeda per endpoint (approved / verified /
/// rejected), isinya bisa id polos atau { id }.
AdminBulkResult adminBulkFromJson(Map j, String okKey) => AdminBulkResult(
  done: (j[okKey] as List? ?? const []).length,
  failed: [
    for (final f in (j['failed'] as List? ?? const []))
      (f is Map ? f['message'] : null)?.toString() ?? 'Gagal diproses.',
  ],
);

OvertimeRecapSummary overtimeRecapFromJson(Map j) => OvertimeRecapSummary(
  totalMinutes: _i(j['total_minutes']),
  overtimeCount: _i(j['overtime_count']),
  totalCost: _nN(j['total_cost']),
  employeesCount: _i(j['employees_count']),
  bySubUnit: [
    for (final u in (j['cost_by_sub_unit'] as List? ?? const []))
      SubUnitOvertime(
        name: u['name'] ?? '-',
        cost: _nN(u['cost']),
        minutes: _i(u['minutes']),
        employees: _i(u['employees_count']),
      ),
  ],
);
