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

  await $('Masuk ke Akun Anda').waitUntilVisible();
  await $(TextField).at(0).enterText(username);
  await $(TextField).at(1).enterText('123456');
  await $('Masuk').tap();
  await $('Beranda').waitUntilVisible();
}
