import '../domain/usecases/clock_rules.dart';

/// Teks tombol absen untuk [ClockAction].
extension ClockActionLabels on ClockAction {
  String label({required bool isClockIn}) {
    final kind = isClockIn ? 'Masuk' : 'Pulang';
    return switch (this) {
      ClockAction.locating => 'Mengambil lokasi…',
      ClockAction.locationFailed => 'Lokasi belum didapat',
      ClockAction.fieldDuty => 'Absen Masuk Dinas Luar',
      ClockAction.outsideArea => 'Tetap Absen $kind',
      ClockAction.insideArea => 'Absen $kind Sekarang',
    };
  }
}
