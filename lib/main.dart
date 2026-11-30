import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'features/attendance/presentation/background_sync.dart';
import 'features/auth/presentation/screens/splash_screen.dart';
import 'features/notifications/data/local_notifications.dart';

/// Titik awal aplikasi.
///
/// Jalankan:  flutter run --dart-define-from-file=env/dev.json
///
/// Urutan:
///  1. Siapkan format tanggal Bahasa Indonesia.
///  2. Siapkan notifikasi lokal (pengingat absen) dan sinkron background.
///  3. Tampilkan aplikasi (lib/app/app.dart).
Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();

  // Tahan bingkai pertama sampai logo splash termuat, agar sama persis
  // dengan splash native. Dilepas oleh releaseFirstFrame() di splash_screen.dart.
  // Pengaman: tetap dilepas setelah 2 detik apa pun yang terjadi.
  binding.deferFirstFrame();
  Future<void>.delayed(const Duration(seconds: 2), releaseFirstFrame);
  await initializeDateFormatting('id_ID');

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    // Firebase (proyek mestakara-hr). Konfigurasi dibaca dari
    // android/app/google-services.json, jadi tanpa firebase_options.dart.
    // Gagal inisialisasi tidak boleh menghentikan aplikasi.
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('Firebase gagal diinisialisasi: $e');
    }
    // Tidak di-await: dialog izin notifikasi tidak boleh menahan tampilan pertama.
    unawaited(LocalNotifications.init());
    unawaited(registerBackgroundSync());
  }

  // Edge-to-edge: aplikasi digambar sampai ke balik status bar & bar navigasi
  // (sama seperti splash native, dan wajib di Android 15+). Warna ikon kedua
  // bar diatur otomatis oleh AppStatusBar (lib/app/theme.dart).
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // TODO(sentry): bungkus runApp dengan SentryFlutter.init setelah DSN tersedia.
  // Ingat: isi curhat & data upah tidak boleh dikirim ke Sentry (PRD 6 Privasi).
  runApp(const ProviderScope(child: MestakaraApp()));
}
