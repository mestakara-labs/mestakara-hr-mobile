/// Entity panel admin di aplikasi: Admin Sub Unit & Superadmin (desain page
/// 09 & 10, kontrak /mobile/admin/*). Lapisan domain, Dart murni.
///
/// Hak akses = ability peran web (lihat AdminAbility di auth_entities.dart);
/// Admin Sub Unit otomatis dibatasi server ke sub unitnya.
library;

export 'admin_web_entities.dart';

/// Hitungan kehadiran satu hari (total atau per sub unit).
class AttendanceCounts {
  const AttendanceCounts({
    required this.present,
    required this.late,
    required this.permitSick,
    required this.notClocked,
    this.permit = 0,
    this.sick = 0,
    this.leave = 0,
    this.outsideArea = 0,
  });

  final int present; // hadir
  final int late; // terlambat
  final int permitSick; // izin + sakit + cuti
  final int permit;
  final int sick;
  final int leave;

  /// Terjadwal tetapi belum ada absen ("Belum absen").
  final int notClocked;

  /// Absen luar area belum ditinjau (hanya total).
  final int outsideArea;
}

/// Kehadiran satu sub unit hari itu.
class SubUnitAttendance {
  const SubUnitAttendance({
    required this.id,
    required this.name,
    required this.employees,
    required this.counts,
  });

  final String id;
  final String name;
  final int employees;
  final AttendanceCounts counts;
}

/// Beranda panel admin (GET /mobile/admin/overview).
class AdminOverview {
  const AdminOverview({
    required this.date,
    required this.subUnitCount,
    required this.employeeCount,
    required this.today,
    required this.bySubUnit,
    this.subUnitName,
    this.pendingLeave,
    this.pendingOvertime,
  });

  final DateTime date;
  final String? subUnitName; // null = seluruh sub unit
  final int subUnitCount;
  final int employeeCount;
  final AttendanceCounts today;
  final List<SubUnitAttendance> bySubUnit;

  /// Menunggu keputusan akun ini; null = tidak punya hak approval.
  final int? pendingLeave;
  final int? pendingOvertime;
}

/// Siapa yang mencatat absen.
class RecordedBy {
  const RecordedBy({required this.kind, this.name});

  final String kind; // self | supervisor | admin | import
  final String? name;
}

/// Karyawan di layar "Absenkan Karyawan" (GET /mobile/admin/clock-candidates).
class ClockCandidate {
  const ClockCandidate({
    required this.employeeId,
    required this.name,
    required this.initials,
    required this.locked,
    this.nik,
    this.positionTitle,
    this.subUnitName,
    this.workGroupName,
    this.employmentStatus,
    this.clockInAt,
    this.clockOutAt,
    this.recordedBy,
    this.lockReason,
    this.lockLabel,
    this.windowOpen,
    this.windowClose,
    this.windowIsOpen,
  });

  final String employeeId;
  final String name;
  final String initials;
  final String? nik;
  final String? positionTitle;
  final String? subUnitName;
  final String? workGroupName;
  final String? employmentStatus;
  final String? clockInAt; // "HH:MM"
  final String? clockOutAt;
  final RecordedBy? recordedBy;

  /// Tidak bisa dipilih: already_clocked | on_leave | period_locked.
  final bool locked;
  final String? lockReason;

  /// Mis. "Diabsenkan atasan (Budi Santoso) · 07:01".
  final String? lockLabel;

  /// Jendela absen shift karyawan hari ini ("HH:MM").
  final String? windowOpen;
  final String? windowClose;
  final bool? windowIsOpen;
}

/// Daftar calon "Absenkan Karyawan" + hitungan chip filter.
class ClockCandidates {
  const ClockCandidates({
    required this.date,
    required this.clockType,
    required this.notClockedIn,
    required this.notClockedOut,
    required this.all,
    required this.items,
    required this.page,
    required this.total,
  });

  final DateTime date;
  final String clockType; // in | out
  final int notClockedIn;
  final int notClockedOut;
  final int all;
  final List<ClockCandidate> items;
  final int page;
  final int total;
}

/// Isian "Absenkan Karyawan". Waktu = saat server menerima.
class AdminClockSubmission {
  const AdminClockSubmission({
    required this.clockType,
    required this.employeeIds,
    required this.latitude,
    required this.longitude,
    required this.reason,
    this.accuracyM,
  });

  final String clockType; // in | out
  final List<String> employeeIds;
  final double latitude;
  final double longitude;
  final double? accuracyM;

  /// Wajib, 5–500 karakter (pilihan + teks digabung).
  final String reason;
}

/// Karyawan yang dilewati saat diabsenkan admin.
class ClockSkipped {
  const ClockSkipped({
    required this.employeeId,
    required this.name,
    required this.reason,
    this.message,
  });

  final String employeeId;
  final String name;

  /// already_clocked | on_leave | already_complete | period_locked |
  /// not_found | failed
  final String reason;
  final String? message;
}

/// Hasil POST /mobile/admin/clock.
class AdminClockResult {
  const AdminClockResult({
    required this.at,
    required this.clockType,
    required this.createdNames,
    required this.skipped,
    this.locationName,
    this.inside,
    this.distanceM,
  });

  final DateTime at;
  final String clockType;
  final String? locationName;
  final bool? inside;
  final num? distanceM;
  final List<String> createdNames;
  final List<ClockSkipped> skipped;
}

/// Rekap upah satu sub unit.
class SubUnitPayroll {
  const SubUnitPayroll({
    required this.name,
    required this.employees,
    required this.net,
    required this.basePay,
    required this.overtimePay,
    required this.deductions,
  });

  final String name;
  final int employees;
  final num net;
  final num basePay;
  final num overtimePay;
  final num deductions;
}

/// Rekap Upah per periode (GET /mobile/admin/payroll-recap). Akses dicatat
/// di log audit.
class PayrollRecap {
  const PayrollRecap({
    required this.period,
    required this.isLocked,
    required this.employees,
    required this.net,
    required this.gross,
    required this.basePay,
    required this.overtimePay,
    required this.deductions,
    required this.bySubUnit,
  });

  final String period; // YYYY-MM
  final bool isLocked;
  final int employees;
  final num net;
  final num gross;
  final num basePay;
  final num overtimePay;
  final num deductions;
  final List<SubUnitPayroll> bySubUnit;
}

/// File hasil unduhan (xlsx/pdf) yang sudah tersimpan di HP.
class DownloadedFile {
  const DownloadedFile({required this.path, required this.name});

  final String path;
  final String name;
}
