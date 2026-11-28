import '../../../core/formatters.dart';
import '../domain/organization_entities.dart';

/// JSON API → entity organisasi. Satu-satunya tempat nama kolom API dikenal.

WorkGroup workGroupFromJson(Map<String, dynamic> j) {
  final sup = j['supervisor'] as Map<String, dynamic>? ?? {};
  return WorkGroup(
    name: j['name'] ?? '-',
    subUnitName: j['sub_unit_name'] ?? '',
    workPattern: j['work_pattern'] ?? '-',
    employmentStatus: j['employment_status'] ?? '-',
    locations: [
      for (final l in (j['locations'] as List? ?? []))
        (name: l['name'] as String, radiusM: l['radius_m'] as num),
    ],
    weekPattern: (j['week_pattern'] as List? ?? [])
        .map((e) => e.toString())
        .toList(),
    supervisorName: sup['name'] ?? '-',
    supervisorPosition: sup['position_name'] ?? '',
    supervisorPhone: sup['phone'],
    members: (j['members'] as List? ?? [])
        .map((e) => groupMemberFromJson(e))
        .toList(),
  );
}

GroupMember groupMemberFromJson(Map<String, dynamic> j) => GroupMember(
  name: j['name'] ?? '',
  positionName: j['position_name'] ?? '',
  todayCode: j['today_code'] ?? '-',
  isMe: j['is_me'] == true,
);

AssignmentHistory assignmentHistoryFromJson(Map<String, dynamic> j) =>
    AssignmentHistory(
      serviceLength: j['service_length'] ?? '-',
      employmentStatus: j['employment_status'] ?? '-',
      items: (j['items'] as List? ?? [])
          .map((e) => assignmentFromJson(e))
          .toList(),
    );

Assignment assignmentFromJson(Map<String, dynamic> j) => Assignment(
  positionName: j['position_name'] ?? '',
  unitName: j['unit_name'] ?? '',
  startDate: parseDate(j['start_date']),
  endDate: parseDate(j['end_date']),
  duration: j['duration'] ?? '',
  status: j['assignment_status'] ?? '',
  decreeNumber: j['decree_number'] ?? '-',
  decreeDate: parseDate(j['decree_date']),
);

OrgPerson orgPersonFromJson(Map<String, dynamic> j) => OrgPerson(
  employeeId: j['employee_id'].toString(),
  name: j['name'] ?? '',
  initials: j['initials'] ?? '',
  positionTitle: j['position_title'],
  brmLevel: j['brm_level'] as int?,
  employmentStatus: j['employment_status'],
  badge: j['badge'],
  isDirectSupervisor: j['is_direct_supervisor'] == true,
);

List<OrgPerson> _people(Object? list) => [
  for (final p in (list as List? ?? const []))
    orgPersonFromJson(Map<String, dynamic>.from(p)),
];

OrgChart orgChartFromJson(Map<String, dynamic> j) {
  final subordinates = _people(j['subordinates']);
  return OrgChart(
    title: j['title'] ?? '',
    supervisors: _people(j['supervisors']),
    me: orgPersonFromJson(Map<String, dynamic>.from(j['me'] ?? const {})),
    subordinates: subordinates,
    directSubordinateCount:
        j['direct_subordinate_count'] ?? subordinates.length,
    sourceNote: j['source_note'] ?? '',
  );
}
