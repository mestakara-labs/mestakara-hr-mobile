import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/env.dart';
import '../mock/mock_server.dart';
import 'local_db.dart';
import 'platform/device_identity.dart';
import 'token_storage.dart';

/// Dio ber-token untuk data source fitur (lapisan data).
///
///   final leaveRemoteDataSourceProvider = Provider(
///     (ref) => LeaveRemoteDataSource(ref.watch(dioProvider)),
///   );
///
/// Di tes, ganti dengan `dioProvider.overrideWithValue(...)`.
final dioProvider = Provider<Dio>((ref) => Api.dio);

/// Dio tanpa interceptor token ([Api.plain]), untuk data source login.
/// Di tes, ganti dengan `plainDioProvider.overrideWithValue(...)`.
final plainDioProvider = Provider<Dio>((ref) => Api.plain);

/// Satu-satunya pintu aplikasi ke backend.
///
/// Fitur tidak memakai [Api] langsung: data source menerima Dio lewat
/// [dioProvider] / [plainDioProvider], lalu memanggil
///   final res = await _dio.get('/mobile/today');
///   final data = res.data['data'];
///
/// Yang diurus di sini:
///  - Menambah header `Authorization: Bearer <access token>`.
///  - Menambah header `X-Pending-Events` ([PendingEventsInterceptor]).
///  - Jika server menjawab 401, tukar refresh token lalu ulangi request (7.5).
///  - Jika refresh gagal, panggil [onSessionExpired] (kembali ke login).
///  - Jika Env.useMock = true, jaringan diganti oleh MockServer (lib/mock).
class Api {
  static final Dio dio = _create(withAuth: true);

  /// Dio tanpa interceptor token, khusus untuk login & refresh.
  static final Dio _plainDio = _create(withAuth: false);
  static Dio get plain => _plainDio;

  /// Diisi oleh SessionController. Dipanggil saat refresh token tidak berlaku.
  static void Function()? onSessionExpired;

  /// Diisi oleh SessionController. Dipanggil saat /mobile/admin/* membalas
  /// 403: peran admin mungkin baru dicabut di web (token mobile tetap
  /// berlaku), jadi profil dimuat ulang tanpa logout.
  static void Function()? onAdminForbidden;

  static Dio _create({required bool withAuth}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: Env.apiBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: {'Accept': 'application/json'},
      ),
    );
    if (Env.useMock) dio.httpClientAdapter = MockServer();
    dio.interceptors.add(PendingEventsInterceptor());
    if (withAuth) dio.interceptors.add(_AuthInterceptor());
    return dio;
  }

  /// Menukar refresh token dengan pasangan token baru.
  /// Mengembalikan true jika berhasil.
  static Future<bool> refreshTokens() async {
    final refreshToken = await TokenStorage.readRefreshToken();
    if (refreshToken == null) return false;
    try {
      final res = await _plainDio.post(
        '/mobile/refresh',
        data: {
          'refresh_token': refreshToken,
          'device_id': await DeviceIdentity.deviceId(),
        },
      );
      final data = res.data['data'];
      await TokenStorage.saveTokens(
        accessToken: data['access_token'],
        refreshToken: data['refresh_token'],
      );
      return true;
    } on DioException catch (e) {
      // Tidak ada sinyal: token tetap disimpan, coba lagi nanti (SYNC-07).
      if (ApiException.from(e).isNetworkError) rethrow;
      return false;
    }
  }
}

/// Menambah header `X-Pending-Events: <jumlah absen belum terkirim di HP>`
/// di SETIAP request (termasuk login & refresh). Server menyimpannya agar
/// Superadmin di web bisa melihat "absen tertunda di HP".
///
/// Bila antrean tidak terbaca (mis. database belum siap), header tidak
/// dikirim — request tidak boleh gagal karena header ini.
class PendingEventsInterceptor extends Interceptor {
  /// [count] bisa diganti di tes.
  PendingEventsInterceptor({Future<int> Function()? count})
    : _count = count ?? LocalDb.countUnsentAttendance;

  static const header = 'X-Pending-Events';

  final Future<int> Function() _count;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      options.headers[header] = '${await _count()}';
    } catch (_) {
      // Abaikan: lihat keterangan kelas.
    }
    handler.next(options);
  }
}

/// Interceptor token. QueuedInterceptor = request diproses satu per satu,
/// sehingga refresh tidak dijalankan berkali-kali bersamaan.
class _AuthInterceptor extends QueuedInterceptor {
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await TokenStorage.readAccessToken();
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 403 &&
        err.requestOptions.path.contains('/mobile/admin/')) {
      Api.onAdminForbidden?.call();
    }

    final alreadyRetried = err.requestOptions.extra['retried'] == true;
    if (err.response?.statusCode != 401 || alreadyRetried) {
      return handler.next(err);
    }

    try {
      final ok = await Api.refreshTokens();
      if (!ok) {
        await TokenStorage.clearTokens();
        Api.onSessionExpired?.call();
        return handler.next(err);
      }
      // Ulangi request awal dengan access token baru. Memakai Dio tanpa
      // interceptor agar tidak menunggu antrean interceptor ini sendiri.
      final options = err.requestOptions;
      options.extra['retried'] = true;
      options.headers['Authorization'] =
          'Bearer ${await TokenStorage.readAccessToken()}';
      final response = await Api.plain.fetch(options);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}

/// Error dari API dalam bentuk yang mudah ditampilkan.
///
/// Format error backend (Laravel):
///   { "message": "...", "code": "device_bound", "errors": {...} }
class ApiException implements Exception {
  ApiException({
    required this.message,
    this.code,
    this.statusCode,
    this.data,
    this.isNetworkError = false,
  });

  final String message;
  final String? code;
  final int? statusCode;
  final dynamic data;

  /// true jika gagal karena tidak ada sinyal / server tidak terjangkau.
  final bool isNetworkError;

  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final body = error.response?.data;
      if (body is Map) {
        return ApiException(
          message: (body['message'] ?? 'Terjadi kesalahan.').toString(),
          code: body['code']?.toString(),
          statusCode: error.response?.statusCode,
          data: body['data'],
        );
      }
      final noConnection =
          error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout;
      if (noConnection) {
        return ApiException(
          message: 'Tidak ada koneksi internet.',
          isNetworkError: true,
        );
      }
    }
    return ApiException(message: 'Terjadi kesalahan. Coba lagi.');
  }

  @override
  String toString() => message;
}
