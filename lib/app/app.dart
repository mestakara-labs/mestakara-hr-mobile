import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/connectivity.dart';
import '../features/notifications/presentation/push_controller.dart';
import 'providers.dart';
import 'router.dart';
import 'theme.dart';

/// ScaffoldMessenger aplikasi: snackbar yang tidak terikat satu layar.
final rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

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
    _timer = Timer.periodic(const Duration(minutes: 15), (_) => _syncNow());
    _syncNow();
    // Notifikasi push (FCM): ketukan notifikasi membuka rute tujuannya.
    unawaited(
      ref.read(pushControllerProvider).start(
        open: (route) => ref.read(routerProvider).push(route),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  /// Kirim antrean absen (SyncQueue). Hasilnya tidak ditunggu: status tiap
  /// absen terlihat di layar Absen Tertunda.
  void _syncNow() => unawaited(ref.read(syncAttendanceProvider)());

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncNow();
  }

  @override
  Widget build(BuildContext context) {
    // Koneksi kembali (offline → online) → kirim antrean.
    ref.listen(isOnlineProvider, (previous, next) {
      if (previous?.value == false && next.value == true) _syncNow();
    });

    ref.listen(sessionProvider, (previous, next) {
      // Baru masuk (login, atau sesi tersimpan saat aplikasi dibuka):
      // kirim token push ke server dan buka notifikasi yang tertunda.
      if (previous?.status != SessionStatus.loggedIn &&
          next.status == SessionStatus.loggedIn) {
        unawaited(ref.read(pushControllerProvider).onLoggedIn());
      }

      // Peran admin dicabut di web saat aplikasi terbuka (masih login).
      if (previous?.user?.admin != null &&
          next.status == SessionStatus.loggedIn &&
          next.user?.admin == null) {
        rootMessengerKey.currentState?.showSnackBar(
          const SnackBar(content: Text('Akses admin Anda telah dicabut.')),
        );
      }
    });

    return MaterialApp.router(
      scaffoldMessengerKey: rootMessengerKey,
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
