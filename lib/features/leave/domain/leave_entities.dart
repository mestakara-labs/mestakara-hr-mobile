/// Entity fitur izin & cuti (lapisan domain, Dart murni).
///
/// Parsing JSON ada di data/leave_mapper.dart (LeaveRequest: di
/// lib/shared/data/leave_request_mapper.dart); teks tampilan (judul,
/// periode, warna status) ada di lib/shared/labels/leave_request_labels.dart.
library;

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
}

/// Satu pengajuan izin atau cuti.
///
/// Dipakai juga oleh fitur persetujuan (lihat approval_entities.dart).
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
}

/// Isian form pengajuan izin/cuti yang akan dikirim.
class LeaveSubmission {
  const LeaveSubmission({
    required this.kind,
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.allDay,
    required this.reason,
    this.startTime,
    this.endTime,
    this.substituteId,
    this.phone,
    this.attachmentBytes,
    this.attachmentName,
  });

  final String kind; // 'leave' (cuti) | 'permit' (izin)
  final String type;
  final DateTime startDate;
  final DateTime endDate;
  final bool allDay;
  final String reason;
  final String? startTime; // '08:00', hanya izin per jam
  final String? endTime;
  final String? substituteId;
  final String? phone;
  final List<int>? attachmentBytes;
  final String? attachmentName;

  bool get isLeave => kind == 'leave';
  bool get hasAttachment => attachmentBytes != null;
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
