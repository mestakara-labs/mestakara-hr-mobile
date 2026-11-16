import '../../../core/formatters.dart';
import '../domain/leave_entities.dart';

/// JSON API → entity izin & cuti. Satu-satunya tempat nama kolom API dikenal.

LeaveSummary leaveSummaryFromJson(Map<String, dynamic> j) => LeaveSummary(
  year: j['year'] ?? DateTime.now().year,
  annualQuota: j['annual_quota'] ?? 0,
  annualRemaining: j['annual_remaining'] ?? 0,
  annualUsed: j['annual_used'] ?? 0,
  pendingDays: j['pending_days'] ?? 0,
  permitsThisMonth: j['permits_this_month'] ?? 0,
  minNoticeDays: j['min_notice_days'] ?? 3,
);

/// Dipakai juga oleh fitur persetujuan (approval_models.dart).
LeaveRequest leaveRequestFromJson(Map<String, dynamic> j) => LeaveRequest(
  id: j['id'].toString(),
  kind: j['kind'] ?? 'permit',
  type: j['type'] ?? '',
  startDate: DateTime.parse(j['start_date']),
  endDate: DateTime.parse(j['end_date'] ?? j['start_date']),
  allDay: j['all_day'] ?? true,
  startTime: j['start_time'],
  endTime: j['end_time'],
  durationDays: j['duration_days'] ?? 0,
  durationHours: j['duration_hours'] ?? 0,
  reason: j['reason'] ?? '',
  status: j['status'] ?? 'pending',
  submittedAt: parseDate(j['submitted_at']) ?? DateTime.now(),
  decidedBy: j['decided_by'],
  decidedAt: parseDate(j['decided_at']),
  rejectReason: j['reject_reason'],
  substituteName: j['substitute_name'],
  phone: j['phone'],
  attachmentName: j['attachment_name'],
);

Substitute substituteFromJson(Map<String, dynamic> j) => Substitute(
  id: j['id'].toString(),
  name: j['name'] ?? '',
  position: j['position'] ?? '',
);

/// Isian form → field multipart POST /mobile/leave-requests (tanpa lampiran).
Map<String, dynamic> leaveSubmissionToFields(LeaveSubmission s) => {
  'kind': s.kind,
  'type': s.type,
  'start_date': Fmt.apiDate(s.startDate),
  'end_date': Fmt.apiDate(s.endDate),
  'all_day': s.allDay ? '1' : '0',
  'reason': s.reason,
  if (s.startTime != null) 'start_time': s.startTime,
  if (s.endTime != null) 'end_time': s.endTime,
  if (s.substituteId != null) 'substitute_id': s.substituteId,
  if (s.phone != null && s.phone!.isNotEmpty) 'phone': s.phone,
};
