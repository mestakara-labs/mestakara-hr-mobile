import 'package:flutter/material.dart';

import '../../../shared/widgets/badges.dart';
import '../domain/home_entities.dart';
import '../domain/usecases/home_rules.dart';
import '../domain/usecases/service_menu.dart';

/// Teks tampilan untuk [TodayShift].
extension TodayShiftLabels on TodayShift {
  /// "Pagi · 08.00–16.00"
  String get label => '$name · ${_dot(startTime)}–${_dot(endTime)}';

  static String _dot(String hhmm) => hhmm.replaceAll(':', '.');
}

/// Salam di header beranda.
extension DayPartLabels on DayPart {
  /// "Selamat pagi/siang/sore/malam" sesuai jam.
  String get greeting => switch (this) {
    DayPart.morning => 'Selamat pagi,',
    DayPart.noon => 'Selamat siang,',
    DayPart.afternoon => 'Selamat sore,',
    DayPart.night => 'Selamat malam,',
  };
}

/// Teks, ikon, warna, dan tujuan satu pintasan di menu Layanan.
extension HomeServiceLabels on HomeService {
  String get label => switch (this) {
    HomeService.proxy => 'Absenkan Bawahan',
    HomeService.history => 'Riwayat Absensi',
    HomeService.schedule => 'Jadwal Shift',
    HomeService.recorded => 'Absen Dicatat',
    HomeService.pending => 'Absen Tertunda',
    HomeService.leave => 'Izin & Cuti',
    HomeService.overtime => 'Lembur',
    HomeService.payslips => 'Slip Upah',
    HomeService.approvals => 'Persetujuan',
    HomeService.profile => 'Profil & Akun',
  };

  IconData get icon => switch (this) {
    HomeService.proxy => Icons.groups_outlined,
    HomeService.history => Icons.history,
    HomeService.schedule => Icons.calendar_today_outlined,
    HomeService.recorded => Icons.fact_check_outlined,
    HomeService.pending => Icons.cloud_upload_outlined,
    HomeService.leave => Icons.description_outlined,
    HomeService.overtime => Icons.timer_outlined,
    HomeService.payslips => Icons.account_balance_wallet_outlined,
    HomeService.approvals => Icons.assignment_turned_in_outlined,
    HomeService.profile => Icons.person_outline,
  };

  Tone get tone => switch (this) {
    HomeService.proxy || HomeService.history || HomeService.payslips => Tone.green,
    HomeService.schedule || HomeService.recorded || HomeService.leave => Tone.blue,
    HomeService.pending || HomeService.overtime => Tone.orange,
    HomeService.approvals || HomeService.profile => Tone.indigo,
  };

  String get path => switch (this) {
    HomeService.proxy => '/proxy',
    HomeService.history => '/history',
    HomeService.schedule => '/schedule',
    HomeService.recorded => '/recorded',
    HomeService.pending => '/pending',
    HomeService.leave => '/leave',
    HomeService.overtime => '/overtime',
    HomeService.payslips => '/payslips',
    HomeService.approvals => '/approvals',
    HomeService.profile => '/profile',
  };

  /// true = buka di atas beranda (bisa kembali). false = pindah tab.
  bool get push => switch (this) {
    HomeService.proxy ||
    HomeService.pending ||
    HomeService.leave ||
    HomeService.overtime ||
    HomeService.approvals => true,
    _ => false,
  };
}
