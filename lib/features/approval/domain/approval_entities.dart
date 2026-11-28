/// Entity fitur persetujuan atasan (lapisan domain, Dart murni).
///
/// Parsing JSON ada di data/approval_mapper.dart; teks tampilan (inisial,
/// badge Cuti/Izin) ada di presentation/approval_labels.dart.
library;

import '../../leave/domain/leave_entities.dart';

/// Ringkasan di atas daftar Persetujuan Tim (APPR-01).
class ApprovalSummary {
  const ApprovalSummary({
    required this.pending,
    required this.pendingLeave,
    required this.pendingPermit,
    this.pendingOvertime = 0,
    this.pendingFieldDuty = 0,
    required this.approvedThisMonth,
    required this.rejectedThisMonth,
    required this.teamOnLeaveToday,
  });

  final int pending;
  final int pendingLeave;
  final int pendingPermit;
  final int pendingOvertime;
  final int pendingFieldDuty;
  final int approvedThisMonth;
  final int rejectedThisMonth;
  final int teamOnLeaveToday;
}

extension ApprovalSummaryBreakdown on ApprovalSummary {
  /// "1 izin, 1 lembur". Izin selalu ditulis; cuti (data lama dari server),
  /// lembur, dan dinas luar hanya bila ada. Pengajuan cuti sudah dihapus
  /// dari aplikasi (desain 28 Nov 2026).
  String get breakdown => [
    if (pendingLeave > 0) '$pendingLeave cuti',
    '$pendingPermit izin',
    if (pendingOvertime > 0) '$pendingOvertime lembur',
    if (pendingFieldDuty > 0) '$pendingFieldDuty dinas luar',
  ].join(', ');
}

/// Daftar pengajuan + ringkasannya.
class ApprovalList {
  const ApprovalList({required this.summary, required this.items});

  final ApprovalSummary summary;
  final List<ApprovalItem> items;
}

/// Kehadiran tim pada satu tanggal, mis. "Kam, 12 · 6/8 hadir".
class TeamDay {
  const TeamDay({
    required this.date,
    required this.present,
    required this.total,
  });

  final DateTime date;
  final int present;
  final int total;

  /// true bila ada anggota lain yang juga tidak hadir.
  bool get isTight => total - present > 1;
}

/// Info lembur pada pengajuan persetujuan (request.overtime). Lembur
/// diputuskan atasan LANGSUNG pengaju; satu kiriman ([batchId]) bisa berisi
/// beberapa karyawan, masing-masing satu pengajuan.
class ApprovalOvertime {
  const ApprovalOvertime({
    required this.batchId,
    required this.batchSize,
    required this.submittedByName,
    required this.type,
    this.approvedStartTime,
    this.approvedEndTime,
    this.approvedMinutes,
    this.approvedDescription,
    this.isAdjusted = false,
    this.adjustmentReason,
  });

  final String batchId;
  final int batchSize;
  final String submittedByName;
  final String type; // "Reguler" | "Lembur DW"
  final String? approvedStartTime;
  final String? approvedEndTime;
  final int? approvedMinutes;
  final String? approvedDescription;
  final bool isAdjusted;
  final String? adjustmentReason;
}

/// Hasil keputusan sekaligus (POST /mobile/approvals/decide-bulk).
class BulkDecisionResult {
  const BulkDecisionResult({required this.decided, required this.failed});

  final List<String> decided;

  /// Pesan per pengajuan yang gagal (mis. sudah diputuskan).
  final List<String> failed;
}

/// Satu pengajuan bawahan yang menunggu / sudah diputuskan atasan.
///
/// Isi pengajuannya memakai [LeaveRequest] (fitur izin & cuti) agar
/// judul, periode, dan status tampil sama di kedua fitur.
class ApprovalItem {
  const ApprovalItem({
    required this.id,
    required this.employeeName,
    required this.employeePosition,
    required this.employeeNik,
    required this.subUnitName,
    required this.request,
    this.attachmentSize,
    this.teamWarning,
    this.teamDays = const [],
    this.teamNote,
    this.overtime,
  });

  final String id;
  final String employeeName;
  final String employeePosition;
  final String employeeNik;
  final String subUnitName;
  final LeaveRequest request;
  final String? attachmentSize; // mis. "240 KB"
  final String? teamWarning; // mis. "1 anggota tim juga cuti pada 12 Nov"
  final List<TeamDay> teamDays; // ketersediaan tim pada tanggal pengajuan
  final String? teamNote;

  /// Hanya untuk lembur; null untuk izin & lainnya.
  final ApprovalOvertime? overtime;
}

/// Pilihan cepat alasan penolakan (APPR-04).
const rejectReasons = [
  'Bentrok jadwal tim',
  'Ada agenda penting',
  'Dokumen kurang',
  'Lainnya',
];
