import '../../../core/formatters.dart';
import '../domain/admin_entities.dart';

/// JSON API → entity panel admin. Satu-satunya tempat nama kolom API dikenal.

int _i(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
num _n(Object? v) => v is num ? v : num.tryParse('$v') ?? 0;
String? _s(Object? v) => v?.toString();

AttendanceCounts attendanceCountsFromJson(Map j) => AttendanceCounts(
  present: _i(j['present']),
  late: _i(j['late']),
  permitSick: _i(j['permit_sick']),
  permit: _i(j['permit']),
  sick: _i(j['sick']),
  leave: _i(j['leave']),
  notClocked: _i(j['not_clocked']),
  outsideArea: _i(j['outside_area']),
);

AdminOverview adminOverviewFromJson(Map<String, dynamic> j) {
  final sub = j['sub_unit'];
  final pending = j['pending'] as Map? ?? const {};
  return AdminOverview(
    date: parseDate(j['date']) ?? DateTime.now(),
    subUnitName: sub is Map ? _s(sub['name']) : null,
    subUnitCount: _i(j['sub_unit_count']),
    employeeCount: _i(j['employee_count']),
    today: attendanceCountsFromJson(j['today'] as Map? ?? const {}),
    bySubUnit: [
      for (final u in (j['by_sub_unit'] as List? ?? const []))
        SubUnitAttendance(
          id: '${u['id']}',
          name: u['name'] ?? '',
          employees: _i(u['employees']),
          counts: attendanceCountsFromJson(u as Map),
        ),
    ],
    pendingLeave: pending['leave_requests'] == null ? null : _i(pending['leave_requests']),
    pendingOvertime: pending['overtime_requests'] == null ? null : _i(pending['overtime_requests']),
  );
}

ClockCandidate clockCandidateFromJson(Map j) {
  final by = j['recorded_by'];
  final w = j['window'];
  return ClockCandidate(
    employeeId: '${j['employee_id']}',
    name: j['name'] ?? '',
    initials: j['initials'] ?? '',
    nik: _s(j['nik']),
    positionTitle: _s(j['position_title']),
    subUnitName: _s(j['sub_unit_name']),
    workGroupName: _s(j['work_group_name']),
    employmentStatus: _s(j['employment_status']),
    clockInAt: _s(j['clock_in_at']),
    clockOutAt: _s(j['clock_out_at']),
    recordedBy: by is Map ? RecordedBy(kind: '${by['kind']}', name: _s(by['name'])) : null,
    locked: j['locked'] == true,
    lockReason: _s(j['lock_reason']),
    lockLabel: _s(j['lock_label']),
    windowOpen: w is Map ? _s(w['open']) : null,
    windowClose: w is Map ? _s(w['close']) : null,
    windowIsOpen: w is Map ? w['is_open'] == true : null,
  );
}

ClockCandidates clockCandidatesFromJson(Map<String, dynamic> data, Map? meta) {
  final counts = data['counts'] as Map? ?? const {};
  final m = meta ?? data['meta'] as Map? ?? const {};
  final items = [
    for (final e in (data['items'] as List? ?? const [])) clockCandidateFromJson(e as Map),
  ];
  return ClockCandidates(
    date: parseDate(data['date']) ?? DateTime.now(),
    clockType: data['clock_type'] ?? 'in',
    notClockedIn: _i(counts['not_clocked_in']),
    notClockedOut: _i(counts['not_clocked_out']),
    all: _i(counts['all']),
    items: items,
    page: m['page'] == null ? 1 : _i(m['page']),
    total: m['total'] == null ? items.length : _i(m['total']),
  );
}

Map<String, dynamic> adminClockToJson(AdminClockSubmission s) => {
  'clock_type': s.clockType,
  'employee_ids': s.employeeIds,
  'latitude': s.latitude,
  'longitude': s.longitude,
  if (s.accuracyM != null) 'accuracy_m': s.accuracyM,
  'reason': s.reason,
};

AdminClockResult adminClockResultFromJson(Map<String, dynamic> j) {
  final loc = j['location'];
  return AdminClockResult(
    at: parseDate(j['at']) ?? DateTime.now(),
    clockType: j['clock_type'] ?? 'in',
    locationName: loc is Map ? _s(loc['name']) : null,
    inside: loc is Map ? loc['inside'] as bool? : null,
    distanceM: loc is Map ? loc['distance_m'] as num? : null,
    createdNames: [
      for (final c in (j['created'] as List? ?? const [])) '${c['name']}',
    ],
    skipped: [
      for (final s in (j['skipped'] as List? ?? const []))
        ClockSkipped(
          employeeId: '${s['employee_id']}',
          name: s['name'] ?? '',
          reason: s['reason'] ?? 'failed',
          message: _s(s['message']),
        ),
    ],
  );
}

PayrollRecap payrollRecapFromJson(Map<String, dynamic> j) => PayrollRecap(
  period: j['period'] ?? '',
  isLocked: j['is_locked'] == true,
  employees: _i(j['employees']),
  net: _n(j['net']),
  gross: _n(j['gross']),
  basePay: _n(j['base_pay']),
  overtimePay: _n(j['overtime_pay']),
  deductions: _n(j['deductions']),
  bySubUnit: [
    for (final u in (j['by_sub_unit'] as List? ?? const []))
      SubUnitPayroll(
        name: u['name'] ?? '',
        employees: _i(u['employees']),
        net: _n(u['net']),
        basePay: _n(u['base_pay']),
        overtimePay: _n(u['overtime_pay']),
        deductions: _n(u['deductions']),
      ),
  ],
);
