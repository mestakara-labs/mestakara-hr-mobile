import 'dart:developer' as developer;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Pembungkus Firebase Cloud Messaging (proyek Firebase mestakara-hr).
///
/// Push membawa `notification { title, body }` + `data { type, id, route }`.
/// Saat aplikasi di latar / tertutup, Android sendiri yang menampilkan
/// notifikasi; saat aplikasi terbuka, pesan diteruskan lewat [onMessage]
/// dan ditampilkan sebagai notifikasi lokal (lihat push_listener.dart).
/// Tanpa handler latar belakang: notifikasi sudah ditampilkan sistem dan
/// daftar notifikasi dimuat ulang saat aplikasi dibuka.
///
/// Semua method aman dipanggil walau Firebase gagal diinisialisasi
/// (mis. konfigurasi tidak ada): hasilnya kosong / null, tanpa exception.
class PushMessaging {
  static bool get available => Firebase.apps.isNotEmpty;

  static FirebaseMessaging get _fm => FirebaseMessaging.instance;

  // Token FCM klasik (getToken / onTokenRefresh) sengaja dipakai walau
  // ditandai usang di firebase_messaging 17: penggantinya (register /
  // onRegistered) memberi Firebase Installation ID untuk "direct send",
  // yang mengubah cara server mengirim. Pindah setelah kontrak push API
  // disepakati.

  /// Token perangkat; null bila Firebase tidak tersedia atau gagal
  /// (mis. tanpa Google Play Services / tanpa sinyal).
  static Future<String?> token() async {
    if (!available) return null;
    try {
      // ignore: deprecated_member_use
      return await _fm.getToken();
    } catch (e) {
      developer.log('Token FCM gagal diambil: ${e.runtimeType}', name: 'push');
      return null;
    }
  }

  static Stream<String> get onTokenRefresh =>
      // ignore: deprecated_member_use
      available ? _fm.onTokenRefresh : const Stream.empty();

  /// Pesan yang tiba saat aplikasi terbuka.
  static Stream<RemoteMessage> get onMessage =>
      available ? FirebaseMessaging.onMessage : const Stream.empty();

  /// Notifikasi push diketuk saat aplikasi di latar belakang.
  static Stream<RemoteMessage> get onMessageOpenedApp =>
      available ? FirebaseMessaging.onMessageOpenedApp : const Stream.empty();

  /// Notifikasi push yang membuka aplikasi dari keadaan tertutup.
  static Future<RemoteMessage?> initialMessage() async =>
      available ? _fm.getInitialMessage() : null;
}

/// Rute tujuan dari `data.route`; hanya rute dalam aplikasi ("/…").
/// Kosong / tidak dikenal → daftar Notifikasi.
String pushRouteOf(Map<String, dynamic> data) {
  final route = data['route']?.toString() ?? '';
  return route.startsWith('/') && !route.startsWith('//') ? route : '/notifications';
}
