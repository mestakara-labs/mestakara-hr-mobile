import 'package:flutter/material.dart';
import 'package:patrol/patrol.dart';

import 'common.dart';

/// Tes end-to-end fitur hasil refactor fase 2: notifikasi, jadwal, lembur,
/// profil (data diri, kelompok kerja, riwayat jabatan, ganti kata sandi).
///
/// Jalankan:
///   patrol test -t patrol_test/phase2_features_test.dart --dart-define-from-file=env/dev.json
void main() {
  patrolTest('notifikasi, jadwal, lembur, dan profil', ($) async {
    await openAppAndLogin($);
    final back = $(Icons.arrow_back); // tombol kembali SubPage

    // Notifikasi (lonceng di Beranda).
    await $(Icons.notifications_none).tap();
    await $('Notifikasi').waitUntilVisible();
    await back.tap();

    // Lembur: keterangan kosong ditolak use case RecordOvertime.
    await $('Lembur').scrollTo().tap();
    await $('Total lembur bulan ini').waitUntilVisible();
    await $('Catat Lembur').tap();
    await $('Kirim Pengajuan').waitUntilVisible().tap();
    await $('Keterangan wajib diisi.').waitUntilVisible();
    await $(TextField).enterText('Panen raya blok A');
    await $('Kirim Pengajuan').tap();
    await $('Lembur dicatat dan dikirim ke atasan untuk disetujui.')
        .waitUntilVisible();
    await back.tap();

    // Jadwal (tab bawah).
    await $('Jadwal').tap();
    await $('Jadwal Shift').waitUntilVisible();

    // Profil: data diri, kelompok kerja, riwayat jabatan.
    await $('Profil').tap();
    await $('Data Diri').tap();
    await $('Nama Lengkap').waitUntilVisible();
    await back.tap();
    await $('Kelompok Kerja').tap();
    await $('Kelompok Kerja').waitUntilVisible();
    await back.tap();
    await $('Riwayat Jabatan').tap();
    await $('Riwayat Jabatan').waitUntilVisible();
    await back.tap();

    // Ganti kata sandi: validasi use case ChangePassword.
    await $('Ganti Kata Sandi').scrollTo().tap();
    await $('Simpan Kata Sandi').waitUntilVisible().tap();
    await $('Isi kata sandi saat ini.').waitUntilVisible();
    await $(TextField).at(0).enterText('123456');
    await $(TextField).at(1).enterText('pendek');
    await $(TextField).at(2).enterText('pendek');
    await $('Simpan Kata Sandi').tap();
    await $('Kata sandi baru minimal 8 karakter.').waitUntilVisible();
  });
}
