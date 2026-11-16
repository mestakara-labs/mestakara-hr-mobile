import '../../../core/formatters.dart';
import '../domain/leave_entities.dart';

/// JSON API → entity izin & cuti. Satu-satunya tempat nama kolom API dikenal
/// (kecuali [LeaveRequest]: lihat lib/shared/data/leave_request_mapper.dart).

LeaveSummary leaveSummaryFromJson(Map<String, dynamic> j) => LeaveSummary(
  year: j['year'] ?? DateTime.now().year,
  annualQuota: j['annual_quota'] ?? 0,
  annualRemaining: j['annual_remaining'] ?? 0,
  annualUsed: j['annual_used'] ?? 0,
  pendingDays: j['pending_days'] ?? 0,
  permitsThisMonth: j['permits_this_month'] ?? 0,
  minNoticeDays: j['min_notice_days'] ?? 3,
);

// leaveRequestFromJson ada di lib/shared/data/leave_request_mapper.dart
// karena dipakai bersama fitur persetujuan.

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
