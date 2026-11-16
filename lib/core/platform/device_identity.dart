import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

/// Identitas perangkat untuk ikatan "satu akun satu HP" (AUTH-07).
///
/// device_id = UUID acak yang dibuat sekali lalu disimpan di secure storage.
/// Catatan: jika aplikasi di-uninstall, device_id baru akan dibuat dan
/// Admin SDM perlu melepas ikatan HP lama dari web.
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

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
