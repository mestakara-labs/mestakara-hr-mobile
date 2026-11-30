import 'dart:async';
import 'dart:developer' as developer;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart' show sessionProvider, SessionStatus;
import '../../../core/api_client.dart';
import '../data/local_notifications.dart';
import '../data/push_messaging.dart';
import '../data/push_token_remote_data_source.dart';
import 'notifications_providers.dart';

final pushTokenRemoteDataSourceProvider = Provider(
  (ref) => PushTokenRemoteDataSource(ref.watch(dioProvider)),
);

/// Notifikasi push (FCM) selama aplikasi berjalan.
///
///  - [start]: dengarkan pesan & ketukan notifikasi (sekali, dari app.dart).
///  - [registerToken]: kirim token perangkat ke server setelah login dan
///    setiap kali token diperbarui Firebase.
///  - [unregisterToken]: hapus token di server saat logout.
///
/// Kegagalan server hanya dicatat, tidak pernah ditampilkan ke pengguna.
/// Di produksi push bisa tertunda ± 1 menit (worker antrean API lewat cron).
final pushControllerProvider = Provider(PushController.new);

class PushController {
  PushController(this._ref);

  final Ref _ref;
  final _subs = <StreamSubscription<Object?>>[];
  String? _registered;
  var _nextId = 100000; // terpisah dari id pengingat absen (0, 1, 2, …)

  void Function(String route)? _open;

  /// Rute dari notifikasi yang diketuk sebelum sesi siap (splash / login);
  /// dibuka di [onLoggedIn].
  String? _pending;

  /// [open] membuka rute dalam aplikasi (mis. router.push).
  Future<void> start({required void Function(String route) open}) async {
    if (_open != null) return;
    _open = open;
    LocalNotifications.onTap = (payload) => _openRoute(payload ?? '/notifications');

    _subs
      ..add(PushMessaging.onMessage.listen(_onForeground))
      ..add(PushMessaging.onMessageOpenedApp.listen((m) => _openRoute(pushRouteOf(m.data))))
      ..add(PushMessaging.onTokenRefresh.listen((_) => registerToken()));

    // Aplikasi dibuka dari notifikasi saat tertutup: push sistem, atau
    // notifikasi lokal hasil push yang tiba saat aplikasi terbuka.
    if (await PushMessaging.initialMessage() case final m?) {
      _openRoute(pushRouteOf(m.data));
    } else {
      await LocalNotifications.whenReady;
      if (await LocalNotifications.launchPayload() case final route?) _openRoute(route);
    }
  }

  void _openRoute(String route) {
    if (_ref.read(sessionProvider).status == SessionStatus.loggedIn) {
      _open?.call(route);
    } else {
      _pending = route;
    }
  }

  /// Dipanggil app.dart setiap kali sesi menjadi masuk (login, atau sesi
  /// tersimpan saat aplikasi dibuka).
  Future<void> onLoggedIn() async {
    if (_pending case final route?) {
      _pending = null;
      _open?.call(route);
    }
    await registerToken();
  }

  void _onForeground(RemoteMessage m) {
    _ref.invalidate(notificationsProvider);

    // Peran admin dicabut di web: muat ulang profil (panel admin hilang).
    if (m.data['type'] == 'role_revoked') {
      unawaited(_ref.read(sessionProvider.notifier).refreshUser().catchError((_) {}));
    }

    final n = m.notification;
    if (n == null) return; // data-only: tidak ditampilkan
    unawaited(
      LocalNotifications.showPush(
        id: _nextId++,
        title: n.title,
        body: n.body,
        route: pushRouteOf(m.data),
      ),
    );
  }

  Future<void> registerToken() async {
    if (_ref.read(sessionProvider).status != SessionStatus.loggedIn) return;
    final token = await PushMessaging.token();
    if (token == null) return;
    try {
      await _ref.read(pushTokenRemoteDataSourceProvider).register(token);
      _registered = token;
    } catch (e) {
      developer.log('Token push gagal dikirim: ${e.runtimeType}', name: 'push');
    }
  }

  /// Dipanggil sebelum logout ke server (token login masih berlaku).
  Future<void> unregisterToken() async {
    final token = _registered ?? await PushMessaging.token();
    if (token == null) return;
    try {
      await _ref.read(pushTokenRemoteDataSourceProvider).unregister(token);
    } catch (e) {
      developer.log('Token push gagal dihapus: ${e.runtimeType}', name: 'push');
    }
    _registered = null;
  }
}
