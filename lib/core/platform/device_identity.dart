import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uuid/uuid.dart';

/// Identitas perangkat untuk ikatan "satu akun satu HP" (AUTH-07).
///
/// device_id = UUID acak yang dibuat sekali lalu disimpan di secure storage.
/// Catatan: jika aplikasi di-uninstall, device_id baru akan dibuat dan
/// Superadmin perlu melepas ikatan HP lama dari web.
class DeviceIdentity {
  static const _storage = FlutterSecureStorage();
  static const _key = 'device_id';
  static String? _cachedId;

  static Future<String> deviceId() async {
    if (_cachedId != null) return _cachedId!;
    var id = await _storage.read(key: _key);
    if (id == null) {
      id = const Uuid().v4();
      await _storage.write(key: _key, value: id);
    }
    return _cachedId = id;
  }

  /// Nama perangkat, contoh "Samsung Galaxy A14".
  static Future<String> deviceName() async {
    final info = DeviceInfoPlugin();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final a = await info.androidInfo;
      return '${_capitalize(a.manufacturer)} ${a.model}';
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final i = await info.iosInfo;
      return i.utsname.machine;
    }
    return 'Perangkat tidak dikenal';
  }

  /// 'android' | 'ios', atau null untuk platform lain.
  static String? platform() => switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    _ => null,
  };

  /// Versi OS, contoh "14" (Android) atau "17.4" (iOS). null bila gagal
  /// dibaca: field ini opsional, login tidak boleh gagal karenanya.
  static Future<String?> osVersion() async {
    try {
      final info = DeviceInfoPlugin();
      if (defaultTargetPlatform == TargetPlatform.android) {
        return (await info.androidInfo).version.release;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return (await info.iosInfo).systemVersion;
      }
    } catch (_) {}
    return null;
  }

  /// Versi aplikasi dari pubspec tanpa nomor build, contoh "1.0.3".
  /// Server membandingkannya dengan versi minimum (hr.mobile.min_app_version)
  /// untuk menghitung "aplikasi usang". null bila gagal dibaca.
  static Future<String?> appVersion() async {
    try {
      return (await PackageInfo.fromPlatform()).version;
    } catch (_) {}
    return null;
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
