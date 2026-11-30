import '../../../core/formatters.dart';
import '../domain/auth_entities.dart';

/// JSON API → entity auth. Satu-satunya tempat nama kolom API dikenal.

AppUser appUserFromJson(Map<String, dynamic> j) {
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
    capabilities: capabilitiesFromJson(j['capabilities'] ?? {}),
    deviceName: device?['name'],
    deviceBoundAt: parseDate(device?['bound_at']),
    admin: adminAccessFromJson(j['admin']),
  );
}

AdminAccess? adminAccessFromJson(Object? j) {
  if (j is! Map) return null;
  final sub = j['sub_unit'];
  return AdminAccess(
    role: (j['role'] ?? '').toString(),
    subUnitId: sub is Map ? sub['id']?.toString() : null,
    subUnitName: sub is Map ? sub['name']?.toString() : null,
    abilities: {for (final a in (j['abilities'] as List? ?? const [])) '$a'},
    managedEmployeesCount: switch (j['managed_employees_count']) {
      final num n => n.toInt(),
      _ => null,
    },
  );
}

Capabilities capabilitiesFromJson(Map<String, dynamic> j) => Capabilities(
  canClockSelf: j['can_clock_self'] == true,
  canClockForSubordinates: j['can_clock_for_subordinates'] == true,
  canApprove: j['can_approve'] == true,
  canSelfService: j['can_self_service'] == true,
  canSubmitOvertime: j['can_submit_overtime'] == true,
  isSuperadmin: j['is_superadmin'] == true,
  isSubUnitAdmin: j['is_sub_unit_admin'] == true,
);

/// Isian login → body JSON POST /mobile/login.
Map<String, dynamic> loginToFields({
  required String login,
  required String password,
  required String deviceId,
  required String deviceName,
  String? platform,
  String? osVersion,
  String? appVersion,
}) => {
  'login': login,
  'password': password,
  'device_id': deviceId,
  'device_name': deviceName,
  // Opsional di kontrak; ditampilkan web di detail Akun & Perangkat.
  if (platform != null) 'platform': platform,
  if (osVersion != null) 'os_version': osVersion,
  // Dibandingkan server dengan versi minimum untuk "aplikasi usang".
  if (appVersion != null) 'app_version': appVersion,
};

/// Jawaban POST /mobile/login. Hanya hidup di lapisan data: token tidak
/// pernah sampai ke domain maupun layar.
class LoginSession {
  const LoginSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userJson,
  });

  final String accessToken;
  final String refreshToken;

  /// JSON mentah pengguna; disimpan apa adanya sebagai cache 'me'
  /// agar terbaca oleh [appUserFromJson] saat offline.
  final Map<String, dynamic> userJson;

  // Sengaja tanpa toString berisi token: jangan sampai tercetak di log.
}

LoginSession loginSessionFromJson(Map<String, dynamic> data) => LoginSession(
  accessToken: data['access_token'],
  refreshToken: data['refresh_token'],
  userJson: Map<String, dynamic>.from(data['user'] as Map),
);
