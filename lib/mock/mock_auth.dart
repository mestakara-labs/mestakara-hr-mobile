import 'mock_db.dart';
import 'mock_server.dart';

/// Endpoint mockup: login, refresh, logout, profil, ganti kata sandi,
/// notifikasi.
final authRoutes = [
  MockRoute('POST', '/mobile/login', _login),
  MockRoute('POST', '/mobile/refresh', _refresh),
  MockRoute('POST', '/mobile/logout', (r) => MockResponse.ok(null)),
  MockRoute('GET', '/mobile/me', (r) => MockResponse.ok(r.user.toJson())),
  MockRoute('POST', '/mobile/change-password', _changePassword),
  MockRoute('GET', '/mobile/notifications', _notifications),
  MockRoute('POST', '/mobile/notifications/read', _readNotifications),
  // Token push (kontrak usulan, lihat push_token_remote_data_source.dart).
  MockRoute('POST', '/mobile/devices/push-token', (r) => MockResponse.ok(null)),
  MockRoute('DELETE', '/mobile/devices/push-token', (r) => MockResponse.ok(null)),
];

/// POST /mobile/login
/// Body: { login, password, device_id, device_name }
MockResponse _login(MockRequest r) {
  final login = (r.body['login'] ?? '').toString();
  final password = (r.body['password'] ?? '').toString();
  final deviceId = (r.body['device_id'] ?? '').toString();
  final deviceName = (r.body['device_name'] ?? '').toString();

  if (login.toLowerCase() == 'hp.lain') {
    return MockResponse.error(
      403,
      'Satu akun hanya untuk satu HP. Untuk pindah HP, minta Admin SDM '
      'melepas ikatan HP lama.',
      code: 'device_bound',
    );
  }

  final user = MockDb.findByLogin(login);
  if (user == null || password != MockDb.password) {
    return MockResponse.error(422, 'Pengenal akun atau kata sandi salah.');
  }

  // Ikat akun ke HP pada login pertama (AUTH-07).
  final bound = MockDb.boundDevices[user.id];
  if (bound != null && bound.deviceId != deviceId) {
    return MockResponse.error(
      403,
      'Satu akun hanya untuk satu HP. Untuk pindah HP, minta Admin SDM '
      'melepas ikatan HP lama.',
      code: 'device_bound',
    );
  }
  MockDb.boundDevices[user.id] ??= (
    deviceId: deviceId,
    deviceName: deviceName,
    boundAt: DateTime.now(),
  );

  return MockResponse.ok({
    'access_token': MockDb.accessTokenFor(user),
    'refresh_token': MockDb.refreshTokenFor(user),
    'expires_in': 3600,
    'user': user.toJson(),
  });
}

/// POST /mobile/refresh
/// Body: { refresh_token, device_id }
MockResponse _refresh(MockRequest r) {
  final user = MockDb.userFromRefreshToken(r.body['refresh_token']?.toString());
  if (user == null) {
    return MockResponse.error(401, 'Sesi berakhir.', code: 'refresh_invalid');
  }
  return MockResponse.ok({
    'access_token': MockDb.accessTokenFor(user),
    'refresh_token': MockDb.refreshTokenFor(user),
    'expires_in': 3600,
  });
}

/// POST /mobile/change-password
/// Body: { current_password, new_password, new_password_confirmation }
MockResponse _changePassword(MockRequest r) {
  r.user; // pastikan login
  if (r.body['current_password'] != MockDb.password) {
    return MockResponse.error(422, 'Kata sandi saat ini salah.');
  }
  final newPassword = (r.body['new_password'] ?? '').toString();
  if (newPassword.length < 8) {
    return MockResponse.error(422, 'Kata sandi baru minimal 8 karakter.');
  }
  return MockResponse.ok({'message': 'Kata sandi berhasil diganti.'});
}

/// Id notifikasi yang sudah dibaca, per akun (meniru kolom read_at).
final _readIds = <String, Set<String>>{};

/// POST /mobile/notifications/read — body {ids?}; tanpa ids = semua.
MockResponse _readNotifications(MockRequest r) {
  // '*' = semua notifikasi akun ini dibaca.
  final ids = (r.body['ids'] as List?)?.map((e) => e.toString()).toSet() ??
      {'*'};
  _readIds.putIfAbsent(r.user.id, () => {}).addAll(ids);
  return MockResponse.ok({'updated': ids.length});
}

/// GET /mobile/notifications
MockResponse _notifications(MockRequest r) {
  final read = _readIds[r.user.id] ?? const <String>{};
  final now = DateTime.now();
  String ago(Duration d) => now.subtract(d).toIso8601String();
  final items = [
    {
      'id': 'n1',
      'type': 'reminder_clock_in',
      'title': 'Pengingat absen masuk',
      'body': 'Shift Pagi dimulai pukul 08.00. Jangan lupa absen masuk.',
      'created_at': ago(const Duration(minutes: 20)),
      'is_read': false,
    },
    {
      'id': 'n2',
      'type': 'period_lock',
      'title': 'Periode payroll segera dikunci',
      'body': 'Periode Oktober dikunci besok. Pastikan tidak ada absen tertunda.',
      'created_at': ago(const Duration(hours: 5)),
      'is_read': false,
    },
    {
      'id': 'n3',
      'type': 'reminder_clock_out',
      'title': 'Pengingat absen pulang',
      'body': 'Shift Pagi selesai pukul 16.00. Jangan lupa absen pulang.',
      'created_at': ago(const Duration(days: 1, hours: 2)),
      'is_read': true,
    },
  ];
  return MockResponse.ok([
    for (final n in items)
      {
        ...n,
        'is_read': n['is_read'] == true ||
            read.contains('*') ||
            read.contains(n['id']),
      },
  ]);
}
