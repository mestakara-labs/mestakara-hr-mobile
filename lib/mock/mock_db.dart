import 'package:flutter/foundation.dart';

/// "Database" mockup di memori. Data hilang saat aplikasi ditutup.
///
/// Akun contoh (kata sandi semua: 123456):
///   siti.rahma   — Karyawan Casual, absen sendiri
///   dewi.lestari — Karyawan Casual + atasan (absen sendiri, absenkan bawahan,
///                  persetujuan)
///   budi.santoso — Karyawan Tetap + atasan (hanya absenkan bawahan)
///   rudi.hartono — Karyawan PKWT tanpa bawahan (tidak ada fitur absen)
///   hp.lain      — contoh akun yang terikat ke HP lain (login ditolak)
///   sri.wahyuni  — Admin Sub Unit, karyawan dikelola di 2 sub unit
///   hendra.gunawan — Superadmin
///   admin.baru   — Admin Sub Unit lama, daftar karyawan dikelola kosong
class MockDb {
  /// Diatur dari menu Profil → "Simulasi offline" (hanya mode mockup).
  /// Memakai ValueNotifier agar indikator Online/Offline ikut berubah.
  static final offlineSimulation = ValueNotifier<bool>(false);
  static bool get simulateOffline => offlineSimulation.value;
  static set simulateOffline(bool v) => offlineSimulation.value = v;

  /// Diatur dari menu Profil → "Simulasi cabut peran admin": meniru
  /// "Hapus akun role" di web. /mobile/admin/* membalas 403 dan /mobile/me
  /// mengirim admin = null, tetapi token tetap berlaku (tidak logout).
  static bool adminRevoked = false;

  static const password = '123456';

  static final users = <MockUser>[
    MockUser(
      id: '101',
      name: 'Siti Rahmawati',
      username: 'siti.rahma',
      email: 'siti.rahma@mestakara.id',
      nik: '2026010112',
      registrationNumber: 'C-0112',
      positionName: 'Pemetik Teh',
      subUnitName: 'Kebun Kertamanah',
      employmentStatus: 'Karyawan Casual',
      workGroupName: 'Regu Petik A',
      supervisorName: 'Dewi Lestari',
      canClockSelf: true,
      canClockForSubordinates: false,
      canApprove: false,
      canSelfService: true,
    ),
    MockUser(
      id: '102',
      name: 'Dewi Lestari',
      username: 'dewi.lestari',
      email: 'dewi.lestari@mestakara.id',
      nik: '2026010045',
      registrationNumber: 'C-0045',
      positionName: 'Mandor Regu Petik',
      subUnitName: 'Kebun Kertamanah',
      employmentStatus: 'Karyawan Casual',
      workGroupName: 'Regu Petik A',
      supervisorName: 'Budi Santoso',
      canClockSelf: true,
      canClockForSubordinates: true,
      canApprove: true,
      canSelfService: true,
      canSubmitOvertime: true,
    ),
    MockUser(
      id: '103',
      name: 'Budi Santoso',
      username: 'budi.santoso',
      email: 'budi.santoso@mestakara.id',
      nik: '19011951',
      registrationNumber: 'T-1951',
      positionName: 'Mandor Kebun',
      subUnitName: 'Kebun Kertamanah',
      employmentStatus: 'Karyawan Tetap',
      workGroupName: '-',
      supervisorName: 'Asisten Kebun',
      canClockSelf: false,
      canClockForSubordinates: true,
      canApprove: true,
      canSelfService: false,
      canSubmitOvertime: true,
    ),
    MockUser(
      id: '104',
      name: 'Rudi Hartono',
      username: 'rudi.hartono',
      email: 'rudi.hartono@mestakara.id',
      nik: '19011987',
      registrationNumber: 'P-1987',
      positionName: 'Staf Administrasi',
      subUnitName: 'Kantor Induk',
      employmentStatus: 'Karyawan PKWT',
      workGroupName: '-',
      supervisorName: 'Kepala Tata Usaha',
      canClockSelf: false,
      canClockForSubordinates: false,
      canApprove: false,
      canSelfService: false,
    ),
    MockUser(
      id: '105',
      name: 'Sri Wahyuni',
      username: 'sri.wahyuni',
      email: 'sri.wahyuni@mestakara.id',
      nik: '2019030045',
      registrationNumber: 'T-0045',
      positionName: 'Staf SDM',
      subUnitName: 'Kebun Kertamanah',
      employmentStatus: 'Karyawan Tetap',
      workGroupName: '-',
      supervisorName: 'Kepala Tata Usaha',
      canClockSelf: true,
      canClockForSubordinates: false,
      canApprove: false,
      canSelfService: true,
      admin: {
        'role': 'Admin Sub Unit',
        'sub_unit': {'id': 'su-1', 'name': 'Kebun Kertamanah'},
        'abilities': ['rekap-hadir.lihat', 'absen-manual.kelola', 'lembur.rekap'],
      },
      // Karyawan dikelola: Kebun Kertamanah + satu di Kebun Sedep.
      managedEmployeeIds: const [
        'e201', '101', 'e202', 'e203', 'e204', 'e205', //
        'e302', 'e303', 'e304', 'e305', 'e601',
      ],
    ),
    MockUser(
      id: '107',
      name: 'Asep Sunandar',
      username: 'admin.baru',
      email: 'asep.sunandar@mestakara.id',
      nik: '2018050021',
      registrationNumber: 'T-0021',
      positionName: 'Staf SDM',
      subUnitName: 'Kebun Malabar',
      employmentStatus: 'Karyawan Tetap',
      workGroupName: '-',
      supervisorName: 'Kepala Tata Usaha',
      canClockSelf: false,
      canClockForSubordinates: false,
      canApprove: false,
      canSelfService: true,
      admin: {
        'role': 'Admin Sub Unit',
        'sub_unit': {'id': 'su-2', 'name': 'Kebun Malabar'},
        'abilities': ['rekap-hadir.lihat', 'absen-manual.kelola', 'lembur.rekap'],
      },
      // Akun lama: belum diisi Superadmin.
      managedEmployeeIds: const [],
    ),
    MockUser(
      id: '106',
      name: 'Hendra Gunawan',
      username: 'hendra.gunawan',
      email: 'hendra.gunawan@mestakara.id',
      nik: '2012070018',
      registrationNumber: 'T-0018',
      positionName: 'Kepala SDM',
      subUnitName: 'Kantor Kebun',
      employmentStatus: 'Karyawan Tetap',
      workGroupName: '-',
      supervisorName: 'Manajer Kebun',
      canClockSelf: true,
      canClockForSubordinates: false,
      canApprove: false,
      canSelfService: true,
      admin: {
        'role': 'Superadmin',
        'sub_unit': null,
        'abilities': [
          'rekap-hadir.lihat',
          'absen-manual.kelola',
          'pengajuan.verifikasi',
          'lembur.approval',
          'lembur.sesuaikan',
          'lembur.rekap',
          'upah.kelola',
        ],
      },
    ),
  ];

  /// Header X-Pending-Events terakhir per akun (meniru
  /// user_devices.pending_events_count & pending_reported_at).
  static final pendingEvents = <String, ({int count, DateTime reportedAt})>{};

  /// Ikatan akun ↔ device_id (AUTH-07). Diisi saat login pertama.
  static final boundDevices = <String, ({String deviceId, String deviceName, DateTime boundAt})>{};

  /// Mencari akun dari email / NIK / no. registrasi / username (AUTH-01).
  static MockUser? findByLogin(String login) {
    final key = login.trim().toLowerCase();
    for (final u in users) {
      if ([u.email, u.nik, u.registrationNumber, u.username]
          .any((v) => v.toLowerCase() == key)) {
        return u;
      }
    }
    return null;
  }

  static MockUser? findById(String id) {
    for (final u in users) {
      if (u.id == id) return u;
    }
    return null;
  }

  // Token mockup sengaja berbentuk sederhana: "mock-access-<userId>".
  static String accessTokenFor(MockUser u) => 'mock-access-${u.id}';
  static String refreshTokenFor(MockUser u) => 'mock-refresh-${u.id}';

  static MockUser? userFromAccessToken(String? token) {
    if (token == null || !token.startsWith('mock-access-')) return null;
    return findById(token.replaceFirst('mock-access-', ''));
  }

  static MockUser? userFromRefreshToken(String? token) {
    if (token == null || !token.startsWith('mock-refresh-')) return null;
    return findById(token.replaceFirst('mock-refresh-', ''));
  }
}

/// Akun contoh.
class MockUser {
  MockUser({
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
    required this.canClockSelf,
    required this.canClockForSubordinates,
    required this.canApprove,
    required this.canSelfService,
    this.canSubmitOvertime = false,
    this._admin,
    this.managedEmployeeIds,
  });

  final String id;
  final String name;
  final String username;
  final String email;
  final String nik;
  final String registrationNumber;
  final String positionName;
  final String subUnitName;
  final String employmentStatus;
  final String workGroupName;
  final String supervisorName;
  final bool canClockSelf;
  final bool canClockForSubordinates;
  final bool canApprove;
  final bool canSelfService;

  /// Jabatan Mandor / BRM-5 ke atas (MobileCapabilities::canSubmitOvertime).
  final bool canSubmitOvertime;

  /// Peran admin (me.admin) untuk panel admin; null = karyawan biasa atau
  /// peran sedang dicabut ([MockDb.adminRevoked]).
  final Map<String, dynamic>? _admin;
  Map<String, dynamic>? get admin => MockDb.adminRevoked ? null : _admin;

  /// Karyawan dikelola Admin Sub Unit (diisi Superadmin di web).
  final List<String>? managedEmployeeIds;

  /// Bentuk JSON sama dengan yang diharapkan dari GET /mobile/me.
  Map<String, dynamic> toJson() {
    final device = MockDb.boundDevices[id];
    return {
      'id': id,
      'name': name,
      'username': username,
      'email': email,
      'nik': nik,
      'registration_number': registrationNumber,
      'position_name': positionName,
      'sub_unit_name': subUnitName,
      'employment_status': employmentStatus,
      'work_group_name': workGroupName,
      'supervisor_name': supervisorName,
      'device': device == null
          ? null
          : {
              'name': device.deviceName,
              'bound_at': device.boundAt.toIso8601String(),
            },
      'capabilities': {
        'can_clock_self': canClockSelf,
        'can_clock_for_subordinates': canClockForSubordinates,
        'can_approve': canApprove,
        'can_self_service': canSelfService,
        'can_submit_overtime': canSubmitOvertime,
        'is_superadmin': admin?['role'] == 'Superadmin',
        'is_sub_unit_admin': admin?['role'] == 'Admin Sub Unit',
      },
      'admin': admin == null
          ? null
          : {
              ...?admin,
              // null untuk Superadmin; 0 = daftar belum diisi Superadmin.
              'managed_employees_count': admin?['role'] == 'Superadmin'
                  ? null
                  : (managedEmployeeIds?.length ?? 0),
            },
    };
  }
}
