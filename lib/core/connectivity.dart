import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mock/mock_db.dart';

/// Status online/offline (HOME-06).
///
/// Pemakaian di widget:
///   final online = ref.watch(isOnlineProvider);
///
/// Catatan: "online" di sini berarti HP terhubung ke Wi-Fi/data seluler.
/// Belum tentu server bisa dijangkau — karena itu setiap pengiriman tetap
/// menangani error jaringan.
final isOnlineProvider = StreamProvider<bool>((ref) {
  final controller = StreamController<bool>();
  var hasNetwork = true;

  // Online = ada jaringan DAN (mode mockup) simulasi offline tidak menyala.
  void emit() => controller.add(hasNetwork && !MockDb.simulateOffline);

  final connectivity = Connectivity();
  connectivity.checkConnectivity().then((r) {
    hasNetwork = _hasConnection(r);
    emit();
  });
  final sub = connectivity.onConnectivityChanged.listen((r) {
    hasNetwork = _hasConnection(r);
    emit();
  });
  MockDb.offlineSimulation.addListener(emit);

  ref.onDispose(() {
    sub.cancel();
    MockDb.offlineSimulation.removeListener(emit);
    controller.close();
  });
  return controller.stream;
});

bool _hasConnection(List<ConnectivityResult> results) =>
    results.any((r) => r != ConnectivityResult.none);

/// Cek sekali (di luar widget).
Future<bool> checkOnline() async =>
    _hasConnection(await Connectivity().checkConnectivity()) &&
    !MockDb.simulateOffline;

/// Helper: nilai online saat ini (anggap online selama status belum diketahui).
extension OnlineValue on AsyncValue<bool> {
  bool get isOnline => value ?? true;
}
