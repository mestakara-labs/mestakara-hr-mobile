import 'package:flutter/material.dart';
import 'package:mestakara_hr_mobile/main.dart' as app;
import 'package:patrol/patrol.dart';

/// Tes end-to-end: buka aplikasi bersih, login dengan akun mock, sampai Beranda.
///
/// Jalankan:
///   patrol test -t patrol_test/login_test.dart --dart-define-from-file=env/dev.json
///
/// Akun dari lib/mock/mock_db.dart (USE_MOCK = true).
void main() {
  patrolTest('login dengan akun mock sampai ke Beranda', ($) async {
    app.main();
    await $.pumpAndSettle();

    // Dialog izin notifikasi Android 13+ muncul saat aplikasi pertama dibuka.
    if (await $.platform.mobile.isPermissionDialogVisible()) {
      await $.platform.mobile.grantPermissionWhenInUse();
    }

    await $('Masuk ke Akun Anda').waitUntilVisible();
    await $(TextField).at(0).enterText('siti.rahma');
    await $(TextField).at(1).enterText('123456');
    await $('Masuk').tap();

    await $('Beranda').waitUntilVisible();
  });
}
