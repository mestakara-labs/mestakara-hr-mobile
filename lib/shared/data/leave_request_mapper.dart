import '../../core/formatters.dart';
import '../../features/leave/domain/leave_entities.dart';

/// JSON API → [LeaveRequest].
///
/// Dipakai bersama oleh fitur izin & cuti (leave_remote_data_source.dart)
/// dan fitur persetujuan (approval_mapper.dart, isi pengajuan bawahan).
/// Diletakkan di lib/shared/ karena fitur hanya boleh import `domain/`
/// milik fitur lain (tool/check_imports.dart), sehingga parser ini tetap
/// satu sumber kebenaran untuk kedua fitur.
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
  stage: j['stage'],
);
