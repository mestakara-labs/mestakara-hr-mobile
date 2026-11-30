/// Entity pengguna yang login. Dart murni: tanpa JSON, tanpa UI.
library;

/// Kemampuan pengguna, dihitung server dari status kepegawaian dan relasi
/// jabatan setiap kali login (PRD bagian 3, AUTH-03).
class Capabilities {
  const Capabilities({
    required this.canClockSelf,
    required this.canClockForSubordinates,
    required this.canApprove,
    required this.canSelfService,
    this.canSubmitOvertime = false,
    this.isSuperadmin = false,
    this.isSubUnitAdmin = false,
  });

  /// Absen untuk diri sendiri (Karyawan Casual).
  final bool canClockSelf;

  /// Absenkan bawahan Casual.
  final bool canClockForSubordinates;

  /// Menyetujui pengajuan bawahan (tahap 2).
  final bool canApprove;

  /// Layanan mandiri: upah, lembur, izin, dinas luar (tahap 2).
  final bool canSelfService;

  /// Mengajukan lembur untuk diri sendiri & bawahan: jabatan Mandor atau
  /// BRM-5 ke atas, semua status kepegawaian (desain 28 Nov 2026).
  /// Karyawan lain hanya melihat lembur yang diajukan untuknya.
  final bool canSubmitOvertime;

  /// Peran web yang login di aplikasi: panel admin di Beranda.
  final bool isSuperadmin;
  final bool isSubUnitAdmin;

  /// Tidak punya fitur absen sama sekali (HOME-04).
  bool get hasNoAttendance => !canClockSelf && !canClockForSubordinates;
}

/// Hak akses web (ability) yang membuka menu panel admin.
abstract final class AdminAbility {
  static const attendanceView = 'rekap-hadir.lihat';
  static const manualClock = 'absen-manual.kelola';
  static const leaveVerify = 'pengajuan.verifikasi';
  static const overtimeApproval = 'lembur.approval';
  static const overtimeAdjust = 'lembur.sesuaikan';
  static const overtimeRecap = 'lembur.rekap';
  static const payroll = 'upah.kelola';
}

/// Peran admin akun yang login (me.admin). null untuk karyawan biasa.
class AdminAccess {
  const AdminAccess({
    required this.role,
    required this.abilities,
    this.subUnitId,
    this.subUnitName,
    this.managedEmployeesCount,
  });

  final String role; // "Superadmin" | "Admin Sub Unit"
  final String? subUnitId;
  final String? subUnitName; // null = seluruh sub unit
  final Set<String> abilities;

  /// Jumlah karyawan dikelola Admin Sub Unit (diisi Superadmin di web);
  /// null untuk Superadmin (mengelola semua karyawan).
  final int? managedEmployeesCount;

  bool get isSuperadmin => role == 'Superadmin';

  /// Admin Sub Unit lama yang daftar karyawan dikelolanya belum diisi.
  bool get hasNoManagedEmployees => !isSuperadmin && managedEmployeesCount == 0;
  bool can(String ability) => abilities.contains(ability);

  /// "Admin Sub Unit · Kebun Kertamanah" / "Superadmin SDM · Seluruh Sub Unit".
  String get label => isSuperadmin
      ? 'Superadmin SDM · Seluruh Sub Unit'
      : '$role · ${subUnitName ?? '-'}';
}

/// Data pengguna yang login (GET /mobile/me).
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.nik,
    required this.registrationNumber,
    required this.positionName,
    required this.subUnitName,
    required this.employmentStatus,
    required this.workGroupName,
    required this.supervisorName,
    required this.capabilities,
    this.deviceName,
    this.deviceBoundAt,
    this.admin,
  });

  final String id;
  final String name;
  final String username;
  final String email;
  final String nik;
  final String registrationNumber;

  /// Pengenal singkat untuk tampilan: "NIK 123" atau, bila NIK kosong
  /// (umumnya Karyawan Casual), "No. Reg 7530".
  String get idLabel => nik.trim().isNotEmpty
      ? 'NIK $nik'
      : registrationNumber.trim().isNotEmpty
      ? 'No. Reg $registrationNumber'
      : '-';
  final String positionName;
  final String subUnitName;
  final String employmentStatus; // mis. "Karyawan Casual"
  final String workGroupName;
  final String supervisorName;
  final Capabilities capabilities;
  final String? deviceName; // HP yang terikat (AUTH-13)
  final DateTime? deviceBoundAt;

  /// Panel admin (Admin Sub Unit / Superadmin); null untuk karyawan biasa.
  final AdminAccess? admin;
}
