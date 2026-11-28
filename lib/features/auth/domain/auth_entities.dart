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

  /// Tidak punya fitur absen sama sekali (HOME-04).
  bool get hasNoAttendance => !canClockSelf && !canClockForSubordinates;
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
}
