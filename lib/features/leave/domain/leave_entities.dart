/// Entity fitur izin & cuti (lapisan domain, Dart murni).
///
/// Parsing JSON ada di data/leave_mapper.dart (LeaveRequest: di
/// lib/shared/data/leave_request_mapper.dart); teks tampilan (judul,
/// periode, warna status) ada di lib/shared/labels/leave_request_labels.dart.
library;

/// Ringkasan izin & cuti (GET /mobile/leave-summary, LEAVE-01).
///
/// Karyawan Casual dibayar per hari kerja dan TIDAK punya saldo/hak cuti
/// (keputusan pemilik 18 Nov 2026). Yang ditampilkan hanya akumulasinya.
class LeaveSummary {
  const LeaveSummary({
    required this.year,
    required this.leaveDaysUsed,
    required this.permitDaysUsed,
    required this.pendingDays,
    required this.byType,
    required this.permitsThisMonth,
    required this.minNoticeDays,
  });

  final int year;
  final int leaveDaysUsed; // hari cuti tahun ini
  final int permitDaysUsed; // hari izin tahun ini
  final int pendingDays; // hari yang masih menunggu persetujuan
  final List<LeaveTypeTotal> byType; // akumulasi tahun ini per jenis
  final int permitsThisMonth; // jumlah izin bulan ini
  final int minNoticeDays; // batas minimal pengajuan cuti, mis. 3 (H-3)
}

/// Akumulasi satu jenis izin/cuti dalam setahun, mis. "Sakit · 2 hari".
class LeaveTypeTotal {
  const LeaveTypeTotal({required this.name, required this.days, this.hours = 0});

  final String name;
  final int days;
  final int hours; // izin per jam; 0 bila server tidak mengirim
}

/// Jenis izin/cuti aktif dari server (GET /mobile/leave-types).
///
/// Daftar ini diatur Admin SDM di web (menu Jenis Izin & Cuti), jadi
/// aplikasi tidak lagi menyimpan pilihan tetap.
class LeaveType {
  const LeaveType({
    required this.id,
    required this.group,
    required this.name,
    required this.attendanceCode,
    required this.unit,
    required this.attachmentRule,
    this.attachmentOverDays,
  });

  final String id;
  final String group; // 'permit' (izin) | 'leave' (cuti)
  final String name; // mis. 'Sakit', 'Cuti Tahunan'
  final String attendanceCode; // kode kehadiran, mis. 'S', 'C', 'I', 'K'
  final String unit; // 'day' (hari kalender) | 'workday' (hari kerja) | 'hour'
  /// 'none' | 'optional' | 'required' | 'required_over_days'
  final String attachmentRule;
  final int? attachmentOverDays; // untuk 'required_over_days', mis. 1

  bool get isLeave => group == 'leave';
  bool get isHourly => unit == 'hour';

  /// Lampiran boleh ditambahkan (rule bukan 'none').
  bool get allowsAttachment => attachmentRule != 'none';

  /// Lampiran wajib untuk pengajuan selama [days] hari (LEAVE-04).
  bool attachmentRequired(int days) => switch (attachmentRule) {
    'required' => true,
    'required_over_days' => days > (attachmentOverDays ?? 0),
    _ => false,
  };

  /// Kalimat aturan lampiran untuk banner form, atau null bila tidak wajib.
  String? get attachmentHint => switch (attachmentRule) {
    'required' => '$name wajib melampirkan dokumen pendukung.',
    'required_over_days' =>
      '$name lebih dari ${attachmentOverDays ?? 0} hari wajib melampirkan '
          'dokumen pendukung.',
    _ => null,
  };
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
    this.stage,
  });

  final String id;
  /// 'leave' (cuti) | 'permit' (izin) | 'overtime' (lembur) | 'field_duty'
  /// (dinas luar). Dua jenis terakhir hanya muncul di daftar persetujuan.
  final String kind;
  final String type; // mis. 'Cuti Tahunan', 'Sakit', 'Lembur'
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

  /// Status rinci dari server: pending_supervisor | pending_hr | approved |
  /// rejected | cancelled. null bila server tidak mengirim.
  final String? stage;

  /// Sudah disetujui atasan, menunggu verifikasi Admin SDM.
  bool get isWaitingHr => stage == 'pending_hr';

  bool get isLeave => kind == 'leave';
  bool get isOvertime => kind == 'overtime';
  bool get isFieldDuty => kind == 'field_duty';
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
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.reason,
    this.startTime,
    this.endTime,
    this.substituteId,
    this.phone,
    this.attachmentBytes,
    this.attachmentName,
  });

  final LeaveType leaveType;
  final DateTime startDate;
  final DateTime endDate;
  final String reason;
  final String? startTime; // '08:00', hanya jenis per jam
  final String? endTime;
  final String? substituteId;
  final String? phone;
  final List<int>? attachmentBytes;
  final String? attachmentName;

  String get kind => leaveType.group; // 'leave' (cuti) | 'permit' (izin)
  String get type => leaveType.name;
  bool get isLeave => leaveType.isLeave;

  /// false = izin per jam (ditentukan satuan jenisnya, bukan pilihan pengguna).
  bool get allDay => !leaveType.isHourly;
  bool get hasAttachment => attachmentBytes != null;
}
