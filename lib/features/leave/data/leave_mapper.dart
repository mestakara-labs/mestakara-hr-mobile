import '../../../core/formatters.dart';
import '../domain/leave_entities.dart';

/// JSON API → entity izin & cuti. Satu-satunya tempat nama kolom API dikenal
/// (kecuali [LeaveRequest]: lihat lib/shared/data/leave_request_mapper.dart).

LeaveSummary leaveSummaryFromJson(Map<String, dynamic> j) => LeaveSummary(
  year: j['year'] ?? DateTime.now().year,
  leaveDaysUsed: j['leave_days_used'] ?? 0,
  permitDaysUsed: j['permit_days_used'] ?? 0,
  pendingDays: j['pending_days'] ?? 0,
  byType: [
    for (final t in (j['by_type'] as List? ?? const []))
      LeaveTypeTotal(
        name: t['name'] ?? '',
        days: t['days'] ?? 0,
        hours: t['hours'] ?? 0, // opsional, belum ada di kontrak
      ),
  ],
  permitsThisMonth: j['permits_this_month'] ?? 0,
  minNoticeDays: j['min_notice_days'] ?? 3,
);

LeaveType leaveTypeFromJson(Map<String, dynamic> j) => LeaveType(
  id: j['id'].toString(),
  group: j['group'] ?? 'permit',
  name: j['name'] ?? '',
  attendanceCode: j['attendance_code'] ?? '',
  unit: j['unit'] ?? 'day',
  attachmentRule: j['attachment_rule'] ?? 'optional',
  attachmentOverDays: j['attachment_over_days'],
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
  'leave_type_id': s.leaveType.id,
  'kind': s.kind, // turunan jenis; tetap dikirim agar server lama tidak rusak
  'type': s.type, // nama jenis, idem
  'start_date': Fmt.apiDate(s.startDate),
  'end_date': Fmt.apiDate(s.endDate),
  'all_day': s.allDay ? '1' : '0',
  'reason': s.reason,
  if (s.startTime != null) 'start_time': s.startTime,
  if (s.endTime != null) 'end_time': s.endTime,
  if (s.substituteId != null) 'substitute_id': s.substituteId,
  if (s.phone != null && s.phone!.isNotEmpty) 'phone': s.phone,
};
