import '../../core/formatters.dart';
import '../leave/data/leave_mapper.dart';
import '../leave/domain/leave_entities.dart';

/// Ringkasan di atas daftar Persetujuan Tim (APPR-01).
class ApprovalSummary {
  const ApprovalSummary({
    required this.pending,
    required this.pendingLeave,
    required this.pendingPermit,
    required this.approvedThisMonth,
    required this.rejectedThisMonth,
    required this.teamOnLeaveToday,
  });

  final int pending;
  final int pendingLeave;
  final int pendingPermit;
  final int approvedThisMonth;
  final int rejectedThisMonth;
  final int teamOnLeaveToday;

  factory ApprovalSummary.fromJson(Map<String, dynamic> j) => ApprovalSummary(
    pending: j['pending'] ?? 0,
    pendingLeave: j['pending_leave'] ?? 0,
    pendingPermit: j['pending_permit'] ?? 0,
    approvedThisMonth: j['approved_this_month'] ?? 0,
    rejectedThisMonth: j['rejected_this_month'] ?? 0,
    teamOnLeaveToday: j['team_on_leave_today'] ?? 0,
  );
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

  factory TeamDay.fromJson(Map<String, dynamic> j) => TeamDay(
    date: DateTime.parse(j['date']),
    present: j['present'] ?? 0,
    total: j['total'] ?? 0,
  );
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
    this.balanceBefore,
    this.balanceAfter,
    this.teamDays = const [],
    this.teamNote,
  });

  final String id;
  final String employeeName;
  final String employeePosition;
  final String employeeNik;
  final String subUnitName;
  final LeaveRequest request;
  final String? attachmentSize; // mis. "240 KB"
  final String? teamWarning; // mis. "1 anggota tim juga cuti pada 12 Nov"
  final int? balanceBefore; // sisa cuti saat ini (khusus cuti tahunan)
  final int? balanceAfter; // sisa cuti jika disetujui
  final List<TeamDay> teamDays; // ketersediaan tim pada tanggal pengajuan
  final String? teamNote;

  String get initials => Fmt.initials(employeeName);

  /// "Cuti" atau "Izin" (badge di kanan atas kartu).
  String get kindLabel => request.isLeave ? 'Cuti' : 'Izin';

  factory ApprovalItem.fromJson(Map<String, dynamic> j) {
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
          .map((e) => TeamDay.fromJson(e))
          .toList(),
      teamNote: j['team_note'],
    );
  }
}

/// Pilihan cepat alasan penolakan (APPR-04).
const rejectReasons = [
  'Bentrok jadwal tim',
  'Ada agenda penting',
  'Dokumen kurang',
  'Lainnya',
];
