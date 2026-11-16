import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/env.dart';

/// Pemeriksa integritas HP untuk layar absen.
/// Di tes, ganti dengan `deviceIntegrityProvider.overrideWithValue(...)`.
final deviceIntegrityProvider = Provider<DeviceIntegrity>((ref) => DeviceIntegrity.instance);

/// Hasil pemeriksaan integritas HP (PRD 4.5).
///
/// Dikirim ke server bersama setiap absen, termasuk absen offline (SEC-06).
class IntegrityResult {
  const IntegrityResult({
    required this.rooted,
    required this.emulator,
    required this.mockedLocation,
    required this.developerMode,
  });

  final bool rooted; // SEC-01
  final bool emulator; // SEC-03
  final bool mockedLocation; // SEC-02
  final bool developerMode; // SEC-04: hanya dicatat, tidak memblokir

  static const safe = IntegrityResult(
    rooted: false,
    emulator: false,
    mockedLocation: false,
    developerMode: false,
  );

  /// Absen diblokir bila salah satu terdeteksi.
  bool get isBlocked => rooted || emulator || mockedLocation;

  /// Judul besar di layar "Absen Diblokir".
  String get blockTitle {
    if (rooted) return 'HP di-root';
    if (mockedLocation) return 'Lokasi palsu';
    if (emulator) return 'Emulator';
    return '';
  }

  /// Pesan penjelasan untuk pengguna.
  String get blockMessage {
    if (rooted) {
      return 'HP Anda terdeteksi di-root, tidak dapat melakukan absen.';
    }
    if (mockedLocation) {
      return 'Lokasi palsu terdeteksi. Matikan aplikasi pemalsu lokasi lalu coba lagi.';
    }
    if (emulator) return 'Absen tidak dapat dilakukan dari emulator.';
    return '';
  }

  IntegrityResult copyWith({bool? mockedLocation}) => IntegrityResult(
    rooted: rooted,
    emulator: emulator,
    mockedLocation: mockedLocation ?? this.mockedLocation,
    developerMode: developerMode,
  );

  Map<String, dynamic> toJson() => {
    'rooted': rooted,
    'emulator': emulator,
    'mocked_location': mockedLocation,
    'developer_mode': developerMode,
  };
}

/// Interface pemeriksaan integritas, agar implementasi bisa diganti
/// (misalnya freerasp untuk Android & iOS) tanpa mengubah layar.
abstract class DeviceIntegrity {
  Future<IntegrityResult> check();

  /// Implementasi yang dipakai aplikasi. Ganti baris ini bila memakai
  /// implementasi lain.
  static DeviceIntegrity instance = BasicDeviceIntegrity();
}

/// Implementasi sederhana tanpa library pihak ketiga.
///
/// TODO(integritas): ganti dengan freerasp + Play Integrity (SEC-07) saat
/// konfigurasi dan kunci dari tim sudah tersedia.
/// Lokasi palsu diperiksa terpisah lewat `Position.isMocked` di GpsService.
class BasicDeviceIntegrity implements DeviceIntegrity {
  static const _suPaths = [
    '/system/bin/su',
    '/system/xbin/su',
    '/sbin/su',
    '/system/app/Superuser.apk',
    '/data/local/xbin/su',
    '/data/local/bin/su',
  ];

  @override
  Future<IntegrityResult> check() async {
    if (Env.skipIntegrityCheck || kIsWeb) return IntegrityResult.safe;

    var emulator = false;
    var rooted = false;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final info = await DeviceInfoPlugin().androidInfo;
      emulator = !info.isPhysicalDevice;
      rooted = _suPaths.any((p) => File(p).existsSync());
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final info = await DeviceInfoPlugin().iosInfo;
      emulator = !info.isPhysicalDevice;
    }

    return IntegrityResult(
      rooted: rooted,
      emulator: emulator,
      mockedLocation: false,
      developerMode: false, // TODO(integritas): baca dari freerasp.
    );
  }
}
