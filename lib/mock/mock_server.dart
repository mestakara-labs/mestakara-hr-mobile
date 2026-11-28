import 'dart:convert';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';

import 'mock_admin.dart';
import 'mock_approval.dart';
import 'mock_attendance.dart';
import 'mock_auth.dart';
import 'mock_db.dart';
import 'mock_leave.dart';
import 'mock_organization.dart';
import 'mock_overtime.dart';
import 'mock_payroll.dart';
import 'mock_profile.dart';
import 'mock_proxy.dart';
import 'mock_schedule.dart';

/// SERVER MOCKUP — pengganti backend selama endpoint /api/v1/mobile/* belum
/// tersedia. Aktif bila `USE_MOCK=true` di file env.
///
/// Cara kerja: MockServer dipasang sebagai "adapter jaringan" Dio. Semua
/// request yang biasanya dikirim ke internet dijawab oleh fungsi di
/// file `mock_<fitur>.dart`. Kode aplikasi lain tidak tahu bahwa ini mockup,
/// jadi saat backend siap cukup ubah `USE_MOCK=false`.
///
/// Menambah endpoint mockup:
///   1. Buka (atau buat) file `mock_<fitur>.dart`.
///   2. Tambah `MockRoute('GET', '/mobile/xxx', handlerFn)` ke daftar route.
///   3. Pastikan daftar itu ada di [_allRoutes] di bawah.
class MockServer implements HttpClientAdapter {
  static final List<MockRoute> _allRoutes = [
    ...authRoutes,
    ...attendanceRoutes,
    ...proxyRoutes,
    ...scheduleRoutes,
    ...payrollRoutes,
    ...overtimeRoutes,
    ...leaveRoutes,
    ...approvalRoutes,
    ...organizationRoutes,
    ...profileRoutes,
    ...adminRoutes,
  ];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    // Jeda kecil agar terasa seperti jaringan sungguhan.
    await Future<void>.delayed(const Duration(milliseconds: 350));

    // Tidak ada sinyal (atau "Simulasi offline" di menu Profil) →
    // perlakukan seperti server tidak terjangkau.
    final connection = await Connectivity().checkConnectivity();
    final offline = connection.every((c) => c == ConnectivityResult.none);
    if (offline || MockDb.simulateOffline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'Mock: tidak ada koneksi',
      );
    }

    final request = MockRequest.from(options);
    _recordPendingEvents(request);
    MockResponse response;
    try {
      final match = _findRoute(request);
      response = match == null
          ? MockResponse.error(404, 'Endpoint mockup belum dibuat: '
              '${request.method} ${request.path}')
          : match(request);
    } on MockResponse catch (r) {
      // Handler boleh `throw MockResponse.error(...)` untuk menolak request.
      response = r;
    }

    return ResponseBody.fromString(
      jsonEncode(response.body),
      response.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        'x-server-time': [DateTime.now().toIso8601String()],
      },
    );
  }

  /// Meniru server: simpan header X-Pending-Events ke perangkat akun
  /// (user_devices.pending_events_count). Lihat [MockDb.pendingEvents].
  void _recordPendingEvents(MockRequest request) {
    final count = int.tryParse(request.pendingEvents ?? '');
    final user = MockDb.userFromAccessToken(request.token);
    if (count == null || user == null) return;
    MockDb.pendingEvents[user.id] = (count: count, reportedAt: DateTime.now());
  }

  MockHandler? _findRoute(MockRequest request) {
    for (final route in _allRoutes) {
      if (route.method != request.method) continue;
      final params = route.match(request.path);
      if (params != null) {
        request.params.addAll(params);
        return route.handler;
      }
    }
    return null;
  }

  @override
  void close({bool force = false}) {}
}

typedef MockHandler = MockResponse Function(MockRequest request);

/// Satu endpoint mockup. Path boleh berisi parameter, mis. '/mobile/payslips/{period}'.
class MockRoute {
  MockRoute(this.method, this.pattern, this.handler);

  final String method;
  final String pattern;
  final MockHandler handler;

  Map<String, String>? match(String path) {
    final a = pattern.split('/');
    final b = path.split('/');
    if (a.length != b.length) return null;
    final params = <String, String>{};
    for (var i = 0; i < a.length; i++) {
      if (a[i].startsWith('{') && a[i].endsWith('}')) {
        params[a[i].substring(1, a[i].length - 1)] = Uri.decodeComponent(b[i]);
      } else if (a[i] != b[i]) {
        return null;
      }
    }
    return params;
  }
}

/// Request yang diterima handler mockup.
class MockRequest {
  MockRequest({
    required this.method,
    required this.path,
    required this.query,
    required this.body,
    required this.token,
    this.pendingEvents,
  });

  final String method;
  final String path; // contoh: /mobile/today
  final Map<String, dynamic> query;
  final Map<String, dynamic> body;
  final String? token;
  final String? pendingEvents; // header X-Pending-Events
  final Map<String, String> params = {};

  factory MockRequest.from(RequestOptions o) {
    // Buang awalan base URL, sisakan mis. "/mobile/today".
    final fullPath = o.uri.path;
    final idx = fullPath.indexOf('/mobile/');
    final path = idx >= 0 ? fullPath.substring(idx) : fullPath;

    Map<String, dynamic> body = {};
    if (o.data is Map) body = Map<String, dynamic>.from(o.data as Map);
    if (o.data is FormData) {
      for (final f in (o.data as FormData).fields) {
        body[f.key] = f.value;
      }
      for (final f in (o.data as FormData).files) {
        body[f.key] = f.value.filename;
      }
    }

    final auth = o.headers['Authorization']?.toString();
    return MockRequest(
      method: o.method.toUpperCase(),
      path: path,
      query: o.queryParameters,
      body: body,
      token: auth?.replaceFirst('Bearer ', ''),
      pendingEvents: o.headers['X-Pending-Events']?.toString(),
    );
  }

  /// Pengguna yang sedang login (dibaca dari token mockup).
  /// Melempar 401 bila token tidak dikenal.
  MockUser get user {
    final u = MockDb.userFromAccessToken(token);
    if (u == null) throw MockResponse.error(401, 'Sesi tidak berlaku.');
    return u;
  }
}

/// Jawaban mockup. Bentuknya mengikuti API Resource Laravel: `{ "data": ... }`.
class MockResponse {
  MockResponse(this.status, this.body);

  final int status;
  final Object body;

  factory MockResponse.ok(Object? data, {Map<String, dynamic>? meta}) =>
      MockResponse(200, {'data': data, if (meta != null) 'meta': meta});

  factory MockResponse.error(
    int status,
    String message, {
    String? code,
    Object? data,
  }) => MockResponse(status, {
    'message': message,
    if (code != null) 'code': code,
    if (data != null) 'data': data,
  });
}
