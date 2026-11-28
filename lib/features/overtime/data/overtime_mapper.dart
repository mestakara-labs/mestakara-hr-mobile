import '../../../core/formatters.dart';
import '../domain/overtime_entities.dart';

/// JSON API → entity lembur. Satu-satunya tempat nama kolom API dikenal.

String? _str(Object? v) => v?.toString();

OvertimePerson? _person(Object? j) => j is Map<String, dynamic>
    ? OvertimePerson(
        employeeId: j['employee_id'].toString(),
        name: j['name'] ?? '',
        positionTitle: j['position_title'],
      )
    : null;

OvertimeRow overtimeRowFromJson(Map<String, dynamic> j) => OvertimeRow(
  requestId: _str(j['request_id']),
  number: _str(j['number']),
  employeeId: j['employee_id'].toString(),
  name: j['name'] ?? '',
  initials: j['initials'] ?? '',
  positionTitle: j['position_title'],
  isSelf: j['is_self'] == true,
  status: j['status'] ?? 'pending',
  stage: j['stage'],
  startTime: j['start_time'] ?? '',
  endTime: j['end_time'] ?? '',
  hours: j['hours'] as num? ?? 0,
  approvedStartTime: j['approved_start_time'],
  approvedEndTime: j['approved_end_time'],
  approvedHours: j['approved_hours'] as num?,
  approvedDescription: j['approved_description'],
  isAdjusted: j['is_adjusted'] == true,
  adjustmentReason: j['adjustment_reason'],
  rejectReason: j['reject_reason'],
  noteForEmployee: j['note_for_employee'],
  decidedAt: parseDate(j['decided_at']),
);

OvertimeBatch overtimeBatchFromJson(Map<String, dynamic> j) {
  final sup = j['supervisor'];
  return OvertimeBatch(
    batchId: _str(j['batch_id']),
    entryId: _str(j['entry_id']),
    date: parseDate(j['date']) ?? DateTime.now(),
    startTime: j['start_time'] ?? '',
    endTime: j['end_time'] ?? '',
    hours: j['hours'] as num? ?? 0,
    description: j['description'] ?? '',
    type: j['type'] ?? 'Reguler',
    source: j['source'] ?? 'mobile',
    status: j['status'] ?? 'pending',
    stage: j['stage'],
    submittedAt: parseDate(j['submitted_at']),
    submittedBy: _person(j['submitted_by']),
    isMine: j['is_mine'] == true,
    includesSelf: j['includes_self'] == true,
    employeeCount: j['employee_count'] ?? 1,
    forLabel: j['for_label'] ?? '',
    supervisor: sup is Map<String, dynamic>
        ? OvertimeSupervisorDecision(
            name: sup['name'] ?? '',
            decision: sup['decision'] ?? '',
            decidedAt: parseDate(sup['decided_at']),
          )
        : null,
    employees: [
      for (final e in (j['employees'] as List? ?? const []))
        overtimeRowFromJson(Map<String, dynamic>.from(e)),
    ],
  );
}

List<OvertimeBatch> _batches(Object? items) => [
  for (final e in (items as List? ?? const []))
    overtimeBatchFromJson(Map<String, dynamic>.from(e)),
];

OvertimeMonth overtimeMonthFromJson(Map<String, dynamic> j) {
  final s = j['summary'] as Map<String, dynamic>? ?? {};
  return OvertimeMonth(
    totalHours: s['total_hours'] as num? ?? 0,
    count: s['count'] ?? 0,
    approvedHours: s['approved_hours'] as num? ?? 0,
    pendingHours: s['pending_hours'] as num? ?? 0,
    weekHours: s['week_hours'] as num? ?? 0,
    typeLabel: s['type_label'] ?? 'Lembur reguler',
    maxHoursPerDay: s['max_hours_per_day'] as num? ?? 0,
    maxHoursPerWeek: s['max_hours_per_week'] as num? ?? 0,
    estimatedPay: s['estimated_pay'] as num?,
    estimatedPayWithPending: s['estimated_pay_with_pending'] as num?,
    rulesNote: j['rules_note'] ?? '',
    items: _batches(j['items']),
  );
}

SubordinateProposals subordinateProposalsFromJson(Map<String, dynamic> j) {
  final s = j['summary'] as Map<String, dynamic>? ?? {};
  return SubordinateProposals(
    totalHours: s['total_hours'] as num? ?? 0,
    proposalCount: s['proposal_count'] ?? 0,
    peopleCount: s['people_count'] ?? 0,
    submitterCount: s['submitter_count'] ?? 0,
    pending: s['pending'] ?? 0,
    approved: s['approved'] ?? 0,
    rejected: s['rejected'] ?? 0,
    partial: s['partial'] ?? 0,
    items: _batches(j['items']),
  );
}

OvertimeConflict overtimeConflictFromJson(Map<String, dynamic> j) =>
    OvertimeConflict(
      employeeId: j['employee_id'].toString(),
      employeeName: j['employee_name'] ?? '',
      reason: j['reason'] ?? '',
      message: j['message'] ?? '',
      batchId: _str(j['batch_id']),
      date: parseDate(j['date']),
      startTime: j['start_time'],
      endTime: j['end_time'],
      submittedBy: _person(j['submitted_by']),
      status: j['status'],
    );

/// data.conflicts dari body 422 overtime_conflict.
List<OvertimeConflict> overtimeConflictsFromErrorData(Object? data) {
  final list = data is Map ? data['conflicts'] : null;
  return [
    for (final c in (list as List? ?? const []))
      overtimeConflictFromJson(Map<String, dynamic>.from(c)),
  ];
}

OvertimeCandidates overtimeCandidatesFromJson(Map<String, dynamic> j) =>
    OvertimeCandidates(
      approvalFlow: [
        for (final s in (j['approval_flow'] as List? ?? const []))
          OvertimeApprovalStep(
            step: s['step'] ?? 1,
            role: s['role'] ?? '',
            label: s['label'] ?? '',
            name: s['name'] ?? '',
            positionTitle: s['position_title'],
          ),
      ],
      items: [
        for (final c in (j['items'] as List? ?? const []))
          OvertimeCandidate(
            employeeId: c['employee_id'].toString(),
            name: c['name'] ?? '',
            initials: c['initials'] ?? '',
            positionTitle: c['position_title'],
            brmLevel: c['brm_level'] as int?,
            workGroupName: c['work_group_name'],
            employmentStatus: c['employment_status'],
            isSelf: c['is_self'] == true,
            conflict: c['conflict'] is Map
                ? overtimeConflictFromJson(
                    Map<String, dynamic>.from(c['conflict']),
                  )
                : null,
          ),
      ],
    );

/// Isian form → body POST /mobile/overtimes.
Map<String, dynamic> overtimeSubmissionToFields(OvertimeSubmission s) => {
  'employee_ids': s.employeeIds,
  'date': Fmt.apiDate(s.date),
  'start_time': s.startTime,
  'end_time': s.endTime,
  'description': s.description,
};
