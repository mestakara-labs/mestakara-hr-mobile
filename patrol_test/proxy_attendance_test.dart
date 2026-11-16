import 'package:patrol/patrol.dart';

import 'common.dart';

/// Tes end-to-end fitur Absenkan Bawahan (hasil refactor fase 3):
/// atasan memilih semua bawahan → GPS atasan → kirim → layar hasil.
///
/// Jalankan:
///   patrol test -t patrol_test/proxy_attendance_test.dart --dart-define-from-file=env/dev.json
void main() {
  patrolTest('atasan mengabsenkan semua bawahan', ($) async {
    await openAppAndLogin($, username: 'dewi.lestari');

    await $('Absenkan Bawahan').scrollTo().tap();
    await $('Pilih semua').waitUntilVisible().tap();
    await $(RegExp(r'^Lanjut \(\d+ bawahan\)$')).tap();

    // Tombol aktif setelah GPS atasan didapat (GPS palsu di env/dev.json).
    final submit = $(RegExp(r'^Absenkan .+ \(\d+\)$'));
    await submit.waitUntilVisible(timeout: const Duration(seconds: 30));
    await submit.tap();

    await $('Hasil Absen Bawahan').waitUntilVisible();
    await $('Selesai').scrollTo().tap();
    await $('Beranda').waitUntilVisible();
  });
}
