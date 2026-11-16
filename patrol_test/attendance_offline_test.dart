import 'package:flutter/material.dart';
import 'package:patrol/patrol.dart';

import 'common.dart';

/// Tes end-to-end jalur paling kritis fitur absen (hasil refactor fase 4):
/// absen saat offline → tersimpan di antrean HP → terkirim setelah online.
///
/// Memakai sakelar "Simulasi offline" di Profil (hanya ada saat USE_MOCK).
///
/// Jalankan:
///   patrol test -t patrol_test/attendance_offline_test.dart --dart-define-from-file=env/dev.json
void main() {
  patrolTest('absen offline masuk antrean lalu terkirim saat online', ($) async {
    await openAppAndLogin($);

    // Buka layar absen sekali saat online agar lokasi kerja tersimpan di HP.
    await $('Absen Masuk').tap();
    await $('Absen Masuk Sekarang').scrollTo();
    await $.platform.android.pressBack();
    await $('Beranda').waitUntilVisible();

    // Offline: absen masuk tersimpan di antrean.
    await setSimulateOffline($);
    await $('Beranda').tap();
    await $('Absen Masuk').tap();
    await $('Absen Masuk Sekarang').scrollTo().tap();
    await $('Absen Masuk Tersimpan').waitUntilVisible();
    await $('Lihat Absen Tertunda').scrollTo().tap();
    await $('1 absen belum terkirim').waitUntilVisible();
    await $(Icons.arrow_back).tap();

    // Online kembali: kirim antrean.
    await setSimulateOffline($);
    await $('Beranda').tap();
    await $('Absen Tertunda').scrollTo().tap();
    await $('Kirim Sekarang').tap();
    await $('Semua absen sudah terkirim').waitUntilVisible();
  });
}

/// Mengubah sakelar "Simulasi offline" di tab Profil.
Future<void> setSimulateOffline(PatrolIntegrationTester $) async {
  await $('Profil').tap();
  await $('Simulasi offline').scrollTo().tap();
}
