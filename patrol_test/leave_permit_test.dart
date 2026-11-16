import 'package:flutter/material.dart';
import 'package:patrol/patrol.dart';

import 'common.dart';

/// Tes end-to-end fitur izin & cuti (hasil refactor fase 1):
/// validasi use case → kirim izin → batalkan pengajuan.
///
/// Jalankan:
///   patrol test -t patrol_test/leave_permit_test.dart --dart-define-from-file=env/dev.json
void main() {
  patrolTest('ajukan izin lalu batalkan', ($) async {
    await openAppAndLogin($);

    await $('Izin & Cuti').tap();
    await $('Ajukan Izin').tap();
    await $('Pengajuan Izin').waitUntilVisible();

    // Keterangan kosong ditolak oleh SubmitLeaveRequest (ValidationFailure).
    await $('Kirim Pengajuan Izin').tap();
    await $('Keterangan wajib diisi.').waitUntilVisible();

    // Form izin hanya punya satu kolom teks: keterangan.
    await $(TextField).enterText('Mengantar orang tua ke dokter');
    await $('Kirim Pengajuan Izin').tap();
    await $('Pengajuan izin terkirim ke atasan.').waitUntilVisible();

    // Kembali ke daftar: pengajuan terbaru ada di paling atas.
    await $(RegExp('ketuk untuk batalkan')).first.tap();
    await $('Batalkan pengajuan?').waitUntilVisible();
    await $('Batalkan').tap();
    await $('Pengajuan dibatalkan.').waitUntilVisible();
  });
}
