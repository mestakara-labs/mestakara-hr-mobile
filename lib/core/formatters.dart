import 'package:intl/intl.dart';

/// Kumpulan fungsi format tanggal, jam, dan uang dalam Bahasa Indonesia.
///
/// Locale 'id_ID' diinisialisasi di main.dart (initializeDateFormatting).
class Fmt {
  /// 07.52
  static String time(DateTime? t) =>
      t == null ? '--.--' : DateFormat('HH.mm', 'id_ID').format(t);

  /// 07.52.18
  static String timeWithSeconds(DateTime t) =>
      DateFormat('HH.mm.ss', 'id_ID').format(t);

  /// Selasa, 3 Nov 2026
  static String dayDate(DateTime t) =>
      DateFormat('EEEE, d MMM yyyy', 'id_ID').format(t);

  /// Sel, 3 Nov
  static String shortDayDate(DateTime t) =>
      DateFormat('EEE, d MMM', 'id_ID').format(t);

  /// 3 Nov 2026
  static String date(DateTime t) => DateFormat('d MMM yyyy', 'id_ID').format(t);

  /// November 2026
  static String monthYear(DateTime t) =>
      DateFormat('MMMM yyyy', 'id_ID').format(t);

  /// Sel
  static String weekdayShort(DateTime t) => DateFormat('EEE', 'id_ID').format(t);

  /// 2026-11-03 (format tanggal untuk API)
  static String apiDate(DateTime t) => DateFormat('yyyy-MM-dd').format(t);

  /// 2026-11-20T21:42:26+07:00 — waktu kejadian untuk API, SELALU dengan
  /// offset zona waktu HP. Tanpa offset, server membacanya sebagai UTC
  /// sehingga jam bergeser 7 jam (absen malam pindah ke hari berikutnya).
  static String apiDateTime(DateTime t) {
    final local = t.toLocal();
    final offset = local.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final hh = offset.inHours.abs().toString().padLeft(2, '0');
    final mm = (offset.inMinutes.abs() % 60).toString().padLeft(2, '0');
    return "${DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(local)}$sign$hh:$mm";
  }

  /// 2026-11 (format bulan untuk API)
  static String apiMonth(DateTime t) => DateFormat('yyyy-MM').format(t);

  /// Rp5.591.500
  static String rupiah(num value) =>
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0)
          .format(value);

  /// "Siti Rahmawati" -> "SR"
  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}

/// Membaca DateTime dari string API (boleh null).
DateTime? parseDate(dynamic value) =>
    value == null ? null : DateTime.tryParse(value.toString())?.toLocal();
