import '../../../shared/data/leave_request_mapper.dart';
import '../domain/approval_entities.dart';

/// JSON API → entity persetujuan. Satu-satunya tempat nama kolom API dikenal
/// (isi pengajuan diurai oleh [leaveRequestFromJson] yang dipakai bersama
/// fitur izin & cuti).

ApprovalSummary approvalSummaryFromJson(Map<String, dynamic> j) =>
    ApprovalSummary(
      pending: j['pending'] ?? 0,
      pendingLeave: j['pending_leave'] ?? 0,
      pendingPermit: j['pending_permit'] ?? 0,
      pendingOvertime: j['pending_overtime'] ?? 0,
      pendingFieldDuty: j['pending_field_duty'] ?? 0,
      approvedThisMonth: j['approved_this_month'] ?? 0,
      rejectedThisMonth: j['rejected_this_month'] ?? 0,
      teamOnLeaveToday: j['team_on_leave_today'] ?? 0,
    );

ApprovalList approvalListFromJson(Map<String, dynamic> j) => ApprovalList(
  summary: approvalSummaryFromJson(j['summary']),
  items: (j['items'] as List).map((e) => approvalItemFromJson(e)).toList(),
);

TeamDay teamDayFromJson(Map<String, dynamic> j) => TeamDay(
  date: DateTime.parse(j['date']),
  present: j['present'] ?? 0,
  total: j['total'] ?? 0,
);

ApprovalItem approvalItemFromJson(Map<String, dynamic> j) {
  final employee = j['employee'] as Map<String, dynamic>? ?? {};
  return ApprovalItem(
    id: j['id'].toString(),
    employeeName: employee['name'] ?? '',
    employeePosition: employee['position_name'] ?? '',
    employeeNik: employee['nik'] ?? '',
    subUnitName: employee['sub_unit_name'] ?? '',
    request: leaveRequestFromJson(j['request']),
    attachmentSize: j['attachment_size'],
    teamWarning: j['team_warning'],
    balanceBefore: j['leave_balance_before'],
    balanceAfter: j['leave_balance_after'],
    teamDays: (j['team_availability'] as List? ?? [])
        .map((e) => teamDayFromJson(e))
        .toList(),
    teamNote: j['team_note'],
  );
}
