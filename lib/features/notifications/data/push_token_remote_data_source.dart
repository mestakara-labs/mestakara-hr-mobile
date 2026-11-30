import 'package:dio/dio.dart';

/// Token FCM perangkat di server, agar server bisa mengirim push untuk
/// setiap notifikasi baru (NOTIF-02/03/04).
///
/// Kontrak (API branch feat/role-dikelola, 29 Nov 2026):
///   POST   /mobile/devices/push-token { token ≤512, platform: android|ios } → 204
///   DELETE /mobile/devices/push-token { token } → 204 (tidak ditemukan = 204)
/// Token disimpan di perangkat terikat akun (satu HP = satu token aktif);
/// logout di server juga mengosongkannya. Kegagalan diabaikan pemanggil
/// (mis. server lama tanpa endpoint ini).
class PushTokenRemoteDataSource {
  const PushTokenRemoteDataSource(this._dio);

  final Dio _dio;

  static const _path = '/mobile/devices/push-token';

  Future<void> register(String token, {String platform = 'android'}) =>
      _dio.post(_path, data: {'token': token, 'platform': platform});

  /// Dipanggil saat logout, sebelum token login dicabut server.
  Future<void> unregister(String token) =>
      _dio.delete(_path, data: {'token': token});
}
