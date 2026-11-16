import 'package:flutter/material.dart';
import 'package:mestakara_hr_mobile/main.dart' as app;
import 'package:patrol/patrol.dart';

/// Buka aplikasi bersih lalu login akun mock (lib/mock/mock_db.dart)
/// sampai Beranda tampil.
Future<void> openAppAndLogin(
  PatrolIntegrationTester $, {
  String username = 'siti.rahma',
}) async {
  app.main();
  await $.pumpAndSettle();

  // Dialog izin notifikasi Android 13+ muncul saat aplikasi pertama dibuka.
  if (await $.platform.mobile.isPermissionDialogVisible()) {
    await $.platform.mobile.grantPermissionWhenInUse();
  }

  // Start pertama bisa lambat di emulator; bawaan Patrol hanya 10 detik.
  const slow = Duration(seconds: 30);
  await $('Masuk ke Akun Anda').waitUntilVisible(timeout: slow);
  await $(TextField).at(0).enterText(username);
  await $(TextField).at(1).enterText('123456');
  await $('Masuk').tap();
  await $('Beranda').waitUntilVisible(timeout: slow);
}
