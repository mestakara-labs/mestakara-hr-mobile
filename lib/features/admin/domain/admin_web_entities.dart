/// Entity panel admin dari endpoint web yang dipakai ulang di
/// /mobile/admin/* (rekap daftar hadir, approval izin & lembur, rekap
/// lembur). Lapisan domain, Dart murni. Diekspor oleh admin_entities.dart.
library;

/// Halaman data (paginasi web: meta.current_page / last_page / total).
class Paged<T> {
  const Paged({
    required this.items,
    required this.page,
    required this.lastPage,
    required this.total,
  });

  final List<T> items;
  final int page;
  final int lastPage;
  final int total;

  bool get hasMore => page < lastPage;
}

/// Identitas karyawan (bentuk "Bagian A"), pada tanggal data.
class AdminEmployee {
  const AdminEmployee({
    required this.id,
    required this.name,
    this.nik,
    this.employmentStatus,
    this.positionTitle,
    this.subUnitName,
    this.workGroupName,
  });

  final String id;
  final String name;
  final String? nik;
  final String? employmentStatus; // "Karyawan Casual", ...
  final String? positionTitle;
  final String? subUnitName;
  final String? workGroupName;

  /// "SR" dari "Siti Rahmawati".
  String get initials => name
      .split(' ')
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w[0].toUpperCase())
      .join();

  /// "Casual" dari "Karyawan Casual".
  String? get statusShort => employmentStatus?.replaceFirst('Karyawan ', '');
}

/// Keterangan jam absen, mis. Terlambat 18 menit.
class ClockNote {
  const ClockNote({
    required this.code,
    required this.minutes,
    required this.label,
  });

  final String code; // on_time | late | early_leave | no_clock_out | absent
  final int minutes;
  final String label;
}

/// Satu baris Rekap Daftar Hadir (satu karyawan, satu tanggal).
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.date,
    required this.flags,
    this.employee,
    this.attendanceCode,
    this.shiftName,
    this.clockIn,
    this.clockInNote,
    this.clockOut,
    this.clockOutNote,
    this.recordedByType,
    this.recordedByName,
  });

  final String id;
  final AdminEmployee? employee; // null di riwayat per karyawan
  final DateTime date;
  final String? attendanceCode; // K | DW | I | S | M | C | L
  final String? shiftName;
  final String? clockIn; // "HH:mm"
  final ClockNote? clockInNote;
  final String? clockOut;
  final ClockNote? clockOutNote;

  /// outside_area | offline | by_supervisor | field_duty | manual | ...
  final List<String> flags;
  final String? recordedByType; // self | supervisor | admin
  final String? recordedByName;

  bool get isAbsent => clockInNote?.code == 'absent';
}

/// Filter chip Data Absensi.
enum AttendanceFilter { all, late, absent, outsideArea, bySupervisor }

/// Rekap absensi satu sub unit dalam periode.
class SubUnitAttendanceRecap {
  const SubUnitAttendanceRecap({
    required this.name,
    required this.employees,
    required this.attendanceRate,
    required this.permit,
    required this.sick,
    required this.withoutNotice,
  });

  final String name;
  final int employees;
  final num attendanceRate; // persen
  final int permit;
  final int sick;
  final int withoutNotice;
}

/// Rekap Daftar Hadir per periode (attendance-records/summary).
class AttendanceRecapSummary {
  const AttendanceRecapSummary({
    required this.attendanceRate,
    required this.presentDays,
    required this.scheduledDays,
    required this.permit,
    required this.sick,
    required this.leave,
    required this.withoutNotice,
    required this.bySubUnit,
  });

  final num attendanceRate;
  final int presentDays;
  final int scheduledDays;
  final int permit;
  final int sick;
  final int leave;
  final int withoutNotice; // mangkir
  final List<SubUnitAttendanceRecap> bySubUnit;
}

/// Riwayat absensi satu karyawan dalam rentang (Detail Absensi).
class EmployeeAttendance {
  const EmployeeAttendance({
    required this.workDays,
    required this.present,
    required this.late,
    required this.outsideArea,
    required this.permitSickLeave,
    required this.absent,
    required this.overtimeMinutes,
    required this.items,
  });

  final int workDays;
  final int present;
  final int late;
  final int outsideArea;
  final int permitSickLeave;
  final int absent;
  final int overtimeMinutes;
  final List<AttendanceRecord> items;

  /// Tingkat hadir dalam persen (0 bila tidak ada hari kerja).
  double get rate => workDays == 0 ? 0 : present * 100 / workDays;
}

/// Pengajuan izin untuk persetujuan akhir Superadmin.
class LeaveApproval {
  const LeaveApproval({
    required this.id,
    required this.type,
    required this.employee,
    required this.summary,
    required this.start,
    required this.end,
    required this.status,
    this.number,
    this.timeStart,
    this.timeEnd,
    this.submittedAt,
    this.supervisorName,
    this.supervisorDecision,
    this.supervisorDecidedAt,
    this.attachmentsCount = 0,
    this.attachmentLabel,
  });

  final String id;
  final String? number;
  final String type; // permit | leave | field_duty
  final AdminEmployee employee;
  final String summary; // "Izin · 2 jam"
  final DateTime start;
  final DateTime end;
  final String? timeStart;
  final String? timeEnd;
  final DateTime? submittedAt;
  final String? supervisorName;
  final String? supervisorDecision; // approved | rejected | null
  final DateTime? supervisorDecidedAt;
  final int attachmentsCount;
  final String? attachmentLabel;
  final String status; // pending_supervisor | pending_hr | approved | ...

  bool get isPendingHr => status == 'pending_hr';
}

/// Rentang jam lembur (diajukan / disetujui).
class OvertimeRange {
  const OvertimeRange({
    required this.start,
    required this.end,
    required this.minutes,
  });

  final String start; // "HH:mm"
  final String end;
  final int minutes;
}

/// Rincian hitung upah lembur (PP 35/2021, angka dari server).
class OvertimeCalc {
  const OvertimeCalc({
    required this.hourlyDivisor,
    required this.firstHours,
    required this.firstMultiplier,
    required this.nextHours,
    required this.nextMultiplier,
    this.baseSalary,
    this.hourlyRate,
    this.firstAmount,
    this.nextAmount,
    this.total,
  });

  final int? baseSalary;
  final num hourlyDivisor;
  final int? hourlyRate;
  final num firstHours;
  final num firstMultiplier;
  final int? firstAmount;
  final num nextHours;
  final num nextMultiplier;
  final int? nextAmount;
  final int? total;
}

/// Pengajuan lembur satu karyawan di Approval Lembur Superadmin.
class OvertimeApproval {
  const OvertimeApproval({
    required this.id,
    required this.employee,
    required this.date,
    required this.requested,
    required this.batchId,
    required this.status,
    this.number,
    this.approved,
    this.clockOutAt,
    this.shiftName,
    this.hourlyRate,
    this.requestedCost,
    this.approvedCost,
    this.reason,
    this.approvedDescription,
    this.submittedByName,
    this.submittedByTitle,
    this.supervisorName,
    this.supervisorDecidedAt,
    this.isAdjusted = false,
    this.calcRequested,
    this.adjustmentReason,
  });

  final String id;
  final String? number;
  final AdminEmployee employee;
  final DateTime date;
  final OvertimeRange requested;
  final OvertimeRange? approved;
  final String? clockOutAt; // "HH:mm" absen pulang
  final String? shiftName;

  /// Angka rupiah null tanpa hak upah.kelola.
  final int? hourlyRate;
  final int? requestedCost;
  final int? approvedCost;
  final String? reason;
  final String? approvedDescription;
  final String batchId;
  final String? submittedByName;
  final String? submittedByTitle;
  final String? supervisorName;
  final DateTime? supervisorDecidedAt;
  final String status; // pending_supervisor | pending_hr | approved | rejected
  final bool isAdjusted;

  /// Hanya di detail.
  final OvertimeCalc? calcRequested;
  final String? adjustmentReason;

  bool get isPendingHr => status == 'pending_hr';

  /// Jam selesai lembur melewati absen pulang.
  bool get endsAfterClockOut =>
      clockOutAt != null && requested.end.compareTo(clockOutAt!) > 0;
}

/// Hasil hitung ulang lembur (calculate) untuk layar Sesuaikan.
class OvertimeEstimate {
  const OvertimeEstimate({
    required this.minutes,
    this.cost,
    this.costDifference,
    this.calc,
  });

  final int minutes;
  final int? cost;
  final int? costDifference;
  final OvertimeCalc? calc;
}

/// Isian persetujuan lembur oleh Superadmin. Jam / uraian berbeda dari
/// pengajuan = penyesuaian (butuh lembur.sesuaikan + alasan).
class OvertimeDecision {
  const OvertimeDecision({
    this.start,
    this.end,
    this.description,
    this.adjustmentReason,
    this.noteForEmployee,
  });

  final String? start;
  final String? end;
  final String? description;
  final String? adjustmentReason;
  final String? noteForEmployee;
}

/// Alasan penolakan (kode + teks).
class RejectInput {
  const RejectInput({
    required this.code,
    required this.reason,
    this.noteForEmployee,
  });

  final String code;
  final String reason;
  final String? noteForEmployee;
}

/// Hasil keputusan sekaligus: jumlah berhasil + pesan yang gagal.
class AdminBulkResult {
  const AdminBulkResult({required this.done, required this.failed});

  final int done;
  final List<String> failed;
}

/// Rekap lembur satu sub unit.
class SubUnitOvertime {
  const SubUnitOvertime({
    required this.name,
    required this.cost,
    required this.minutes,
    required this.employees,
  });

  final String name;

  /// null = biaya tidak dihitung (Karyawan Tetap & PKWT).
  final num? cost;
  final int minutes;
  final int employees;
}

/// Rekap Lembur periode (overtime-recap/summary) — hanya lembur disetujui.
class OvertimeRecapSummary {
  const OvertimeRecapSummary({
    required this.totalMinutes,
    required this.overtimeCount,
    required this.totalCost,
    required this.employeesCount,
    required this.bySubUnit,
  });

  final int totalMinutes;
  final int overtimeCount;

  /// null = biaya tidak dihitung. Lembur Karyawan Tetap & PKWT tidak
  /// berbiaya (API mengirim null per baris / per karyawan, 0 di total).
  final num? totalCost;
  final int employeesCount;
  final List<SubUnitOvertime> bySubUnit;

  double get avgHoursPerEmployee =>
      employeesCount == 0 ? 0 : totalMinutes / 60 / employeesCount;
}
