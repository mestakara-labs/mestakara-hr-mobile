import '../../core/formatters.dart';

/// Kemampuan pengguna, dihitung server dari status kepegawaian dan relasi
/// jabatan setiap kali login (PRD bagian 3, AUTH-03).
class Capabilities {
  const Capabilities({
    required this.canClockSelf,
    required this.canClockForSubordinates,
    required this.canApprove,
    required this.canSelfService,
  });

  /// Absen untuk diri sendiri (Karyawan Casual).
  final bool canClockSelf;

  /// Absenkan bawahan Casual.
  final bool canClockForSubordinates;

  /// Menyetujui pengajuan bawahan (tahap 2).
  final bool canApprove;

  /// Layanan mandiri: upah, lembur, izin & cuti, dinas luar (tahap 2).
  final bool canSelfService;

  /// Tidak punya fitur absen sama sekali (HOME-04).
  bool get hasNoAttendance => !canClockSelf && !canClockForSubordinates;

  factory Capabilities.fromJson(Map<String, dynamic> j) => Capabilities(
    canClockSelf: j['can_clock_self'] == true,
    canClockForSubordinates: j['can_clock_for_subordinates'] == true,
    canApprove: j['can_approve'] == true,
    canSelfService: j['can_self_service'] == true,
  );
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
  final String positionName;
  final String subUnitName;
  final String employmentStatus; // mis. "Karyawan Casual"
  final String workGroupName;
  final String supervisorName;
  final Capabilities capabilities;
  final String? deviceName; // HP yang terikat (AUTH-13)
  final DateTime? deviceBoundAt;

  String get initials => Fmt.initials(name);

  factory AppUser.fromJson(Map<String, dynamic> j) {
    final device = j['device'] as Map<String, dynamic>?;
    return AppUser(
      id: j['id'].toString(),
      name: j['name'] ?? '',
      username: j['username'] ?? '',
      email: j['email'] ?? '',
      nik: j['nik'] ?? '',
      registrationNumber: j['registration_number'] ?? '',
      positionName: j['position_name'] ?? '',
      subUnitName: j['sub_unit_name'] ?? '',
      employmentStatus: j['employment_status'] ?? '',
      workGroupName: j['work_group_name'] ?? '-',
      supervisorName: j['supervisor_name'] ?? '-',
      capabilities: Capabilities.fromJson(j['capabilities'] ?? {}),
      deviceName: device?['name'],
      deviceBoundAt: parseDate(device?['bound_at']),
    );
  }
}
