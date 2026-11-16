import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../../app/env.dart';
import '../domain/location_entities.dart';

/// Pengambilan lokasi GPS (ATT-01). Sumber data perangkat (lapisan data).
///
/// Aplikasi mengambil beberapa titik selama beberapa detik lalu memakai
/// titik dengan akurasi terbaik — berguna di area kebun yang GPS-nya lemah.
class GpsService {
  /// Jumlah titik yang diambil.
  static const samples = 5;

  /// Batas waktu per titik.
  static const timeoutPerSample = Duration(seconds: 6);

  /// Pastikan izin lokasi diberikan dan GPS menyala.
  /// Melempar [GpsException] berisi pesan untuk pengguna bila gagal.
  static Future<void> ensurePermission() async {
    if (Env.useFakeGps) return;
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw GpsException('GPS belum aktif. Nyalakan lokasi di pengaturan HP.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw GpsException('Izin lokasi ditolak. Izinkan lokasi agar bisa absen.');
    }
  }

  /// Ambil titik terbaik. [onProgress] dipanggil setiap satu titik selesai
  /// (dipakai layar "Mengambil Lokasi GPS": "Titik 3 dari 5 · akurasi 14 m").
  static Future<GpsFix> bestFix({
    void Function(int done, GpsFix latest)? onProgress,
  }) async {
    await ensurePermission();
    GpsFix? best;

    for (var i = 1; i <= samples; i++) {
      final GpsFix fix;
      try {
        fix = await _readOnce(i);
      } catch (_) {
        continue; // titik ini gagal, coba titik berikutnya
      }
      if (best == null || fix.accuracyM < best.accuracyM) best = fix;
      onProgress?.call(i, fix);
    }

    if (best == null) {
      throw GpsException('Lokasi tidak ditemukan. Pindah ke area terbuka lalu coba lagi.');
    }
    return best;
  }

  static Future<GpsFix> _readOnce(int sampleNo) async {
    if (Env.useFakeGps) {
      // Titik tetap ±29 m dari Kebun Blok A (lihat lib/mock/mock_attendance.dart).
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return GpsFix(
        latitude: -6.77125,
        longitude: 107.61072,
        accuracyM: 20.0 - sampleNo * 2.5,
        isMocked: false,
      );
    }
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        timeLimit: timeoutPerSample,
      ),
    );
    return GpsFix(
      latitude: p.latitude,
      longitude: p.longitude,
      accuracyM: p.accuracy,
      // isMocked hanya tersedia di Android.
      isMocked: defaultTargetPlatform == TargetPlatform.android && p.isMocked,
    );
  }
}

class GpsException implements Exception {
  GpsException(this.message);
  final String message;

  @override
  String toString() => message;
}
