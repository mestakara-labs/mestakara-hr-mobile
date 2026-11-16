import 'package:patrol/patrol.dart';

import 'common.dart';

/// Tes end-to-end: buka aplikasi bersih, login dengan akun mock, sampai Beranda.
///
/// Jalankan:
///   patrol test -t patrol_test/login_test.dart --dart-define-from-file=env/dev.json
void main() {
  patrolTest('login dengan akun mock sampai ke Beranda', ($) async {
    await openAppAndLogin($);
  });
}
