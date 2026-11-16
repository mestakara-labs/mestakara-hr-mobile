import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:workmanager/workmanager.dart';

import 'attendance_providers.dart';

// ------------------------------------------------------- sinkron background

const _taskName = 'mestakara-sync-attendance';

/// Daftarkan sinkronisasi berkala (minimal 15 menit di Android, SYNC-02).
Future<void> registerBackgroundSync() async {
  await Workmanager().initialize(backgroundSyncDispatcher);
  await Workmanager().registerPeriodicTask(
    _taskName,
    _taskName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

/// Dijalankan Android di latar belakang (isolate terpisah).
///
/// Isolate ini tidak punya ProviderScope (tidak ada widget), jadi dependensi
/// dirangkai lewat ProviderContainer dari provider yang sama dengan aplikasi
/// (syncQueueProvider → repository → LocalDb & Dio).
@pragma('vm:entry-point')
void backgroundSyncDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    final container = ProviderContainer();
    try {
      await container.read(syncQueueProvider)();
    } finally {
      container.dispose();
    }
    return true;
  });
}
