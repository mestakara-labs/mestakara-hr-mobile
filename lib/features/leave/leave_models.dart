import '../../core/formatters.dart';
import '../../shared/widgets/badges.dart';

/// Ringkasan izin & cuti (GET /mobile/leave-summary, LEAVE-01).
class LeaveSummary {
  const LeaveSummary({
    required this.year,
    required this.annualQuota,
    required this.annualRemaining,
    required this.annualUsed,
    required this.pendingDays,
    required this.permitsThisMonth,
    required this.minNoticeDays,
  });

  final int year;
  final int annualQuota; // jatah cuti tahunan, mis. 12
  final int annualRemaining; // sisa cuti
  final int annualUsed; // terpakai
  final int pendingDays; // hari cuti yang masih menunggu
  final int permitsThisMonth; // jumlah izin bulan ini
  final int minNoticeDays; // batas minimal pengajuan cuti, mis. 3 (H-3)

  factory LeaveSummary.fromJson(Map<String, dynamic> j) => LeaveSummary(
    year: j['year'] ?? DateTime.now().year,
    annualQuota: j['annual_quota'] ?? 0,
    annualRemaining: j['annual_remaining'] ?? 0,
    annualUsed: j['annual_used'] ?? 0,
    pendingDays: j['pending_days'] ?? 0,
    permitsThisMonth: j['permits_this_month'] ?? 0,
    minNoticeDays: j['min_notice_days'] ?? 3,
  );
}

/// Satu pengajuan izin atau cuti.
///
/// Dipakai juga oleh fitur persetujuan (lihat approval_models.dart).
class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.kind,
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.allDay,
    required this.durationDays,
    required this.durationHours,
    required this.reason,
    required this.status,
    required this.submittedAt,
    this.startTime,
    this.endTime,
    this.decidedBy,
    this.decidedAt,
    this.rejectReason,
    this.substituteName,
    this.phone,
    this.attachmentName,
  });

  final String id;
  final String kind; // 'leave' (cuti) | 'permit' (izin)
  final String type; // mis. 'Cuti Tahunan', 'Sakit', 'Datang Terlambat'
  final DateTime startDate;
  final DateTime endDate;
  final bool allDay; // false = izin per jam
  final String? startTime; // '08:00' (izin per jam)
  final String? endTime;
  final int durationDays;
  final int durationHours;
  final String reason;
  final String status; // pending | approved | rejected | cancelled
  final DateTime submittedAt;
  final String? decidedBy;
  final DateTime? decidedAt;
  final String? rejectReason;
  final String? substituteName;
  final String? phone;
  final String? attachmentName;

  bool get isLeave => kind == 'leave';
  bool get isPending => status == 'pending';

  /// "Cuti Tahunan · 3 hari" atau "Izin Sakit · 1 hari".
  String get title {
    final name = isLeave ? type : 'Izin $type';
    final duration = allDay ? '$durationDays hari' : '$durationHours jam';
    return '$name · $duration';
  }

  /// "11 – 13 Nov 2026" atau "15 Okt 2026 · 08.00 – 10.00".
  String get periodLabel {
    if (!allDay && startTime != null) {
      return '${Fmt.date(startDate)} · ${_dot(startTime!)} – ${_dot(endTime ?? '')}';
    }
    return dateRangeLabel(startDate, endDate);
  }

  String get statusLabel => switch (status) {
    'pending' => 'Menunggu',
    'approved' => 'Disetujui',
    'rejected' => 'Ditolak',
    _ => 'Dibatalkan',
  };

  Tone get statusTone => switch (status) {
    'pending' => Tone.orange,
    'approved' => Tone.green,
    'rejected' => Tone.red,
    _ => Tone.neutral,
  };

  factory LeaveRequest.fromJson(Map<String, dynamic> j) => LeaveRequest(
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
}

/// Calon pengganti selama cuti (rekan satu kelompok kerja).
class Substitute {
  const Substitute({
    required this.id,
    required this.name,
    required this.position,
  });

  final String id;
  final String name;
  final String position; // mis. "Pemetik Teh · Kebun Kertamanah"

  factory Substitute.fromJson(Map<String, dynamic> j) => Substitute(
    id: j['id'].toString(),
    name: j['name'] ?? '',
    position: j['position'] ?? '',
  );
}

/// Jenis izin (LEAVE-03).
const permitTypes = [
  'Sakit',
  'Keperluan Keluarga',
  'Datang Terlambat',
  'Pulang Cepat',
  'Keluar Kantor',
  'Lainnya',
];

/// Jenis cuti.
const leaveTypes = [
  'Cuti Tahunan',
  'Cuti Melahirkan',
  'Cuti Menikah',
  'Cuti Alasan Penting',
];

/// Jumlah hari kerja (Senin–Jumat) dari [start] sampai [end].
/// Server tetap menghitung ulang dari jadwal shift (LEAVE-02).
int countWorkDays(DateTime start, DateTime end) {
  var count = 0;
  for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
    if (d.weekday <= DateTime.friday) count++;
  }
  return count;
}

/// "11 – 13 Nov 2026", "30 Okt – 2 Nov 2026", atau "5 Nov 2026".
String dateRangeLabel(DateTime start, DateTime end) {
  if (start.year == end.year && start.month == end.month) {
    return start.day == end.day
        ? Fmt.date(start)
        : '${start.day} – ${Fmt.date(end)}';
  }
  final startText = start.year == end.year
      ? Fmt.date(start).replaceAll(' ${start.year}', '')
      : Fmt.date(start);
  return '$startText – ${Fmt.date(end)}';
}

/// '08:00' → '08.00'
String _dot(String hhmm) => hhmm.replaceAll(':', '.');
