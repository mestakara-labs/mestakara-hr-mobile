import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/connectivity.dart';
import '../features/attendance/sync_service.dart';
import 'router.dart';
import 'theme.dart';

/// Widget paling atas aplikasi.
///
/// Selain memasang tema & router, widget ini memicu sinkronisasi antrean
/// absen (SYNC-02) saat:
///  - koneksi internet kembali,
///  - aplikasi dibuka kembali dari latar belakang,
///  - setiap 15 menit selama aplikasi terbuka.
class MestakaraApp extends ConsumerStatefulWidget {
  const MestakaraApp({super.key});

  @override
  ConsumerState<MestakaraApp> createState() => _MestakaraAppState();
}

class _MestakaraAppState extends ConsumerState<MestakaraApp>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(minutes: 15), (_) => SyncService.syncNow());
    SyncService.syncNow();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) SyncService.syncNow();
  }

  @override
  Widget build(BuildContext context) {
    // Koneksi kembali (offline → online) → kirim antrean.
    ref.listen(isOnlineProvider, (previous, next) {
      if (previous?.value == false && next.value == true) SyncService.syncNow();
    });

    return MaterialApp.router(
      title: 'Absensi Mestakara',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: ref.watch(routerProvider),
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Status bar default: ikon gelap (latar aplikasi terang).
      builder: (context, child) => AnnotatedRegion(value: AppStatusBar.dark, child: child!),
    );
  }
}
