/// Aturan tombol absen di layar absen masuk/pulang (PRD 4.3, alur 7.3).
///
/// Lokasi di HP hanya pratinjau; server yang memutuskan absen valid atau
/// tidak. Karena itu absen di luar area TETAP boleh dikirim (ditandai
/// "di luar area" dan ditinjau Superadmin).
library;

/// Tahap layar absen.
enum ClockPhase { checking, locating, ready, failed }

/// Keadaan tombol absen; teksnya di presentation/attendance_labels.dart.
enum ClockAction {
  /// Masih memeriksa HP / mengambil GPS.
  locating,

  /// GPS gagal didapat.
  locationFailed,

  /// Mode Dinas Luar (hanya absen masuk).
  fieldDuty,

  /// Di luar area lokasi kerja — tetap boleh absen.
  outsideArea,

  /// Di dalam area lokasi kerja.
  insideArea,
}

/// Keadaan tombol absen untuk tahap & mode saat ini.
ClockAction clockAction({
  required ClockPhase phase,
  required bool isFieldDuty,
  required bool insideArea,
}) {
  if (phase != ClockPhase.ready) {
    return phase == ClockPhase.failed ? ClockAction.locationFailed : ClockAction.locating;
  }
  if (isFieldDuty) return ClockAction.fieldDuty;
  return insideArea ? ClockAction.insideArea : ClockAction.outsideArea;
}

/// Tombol absen aktif bila lokasi sudah didapat dan, pada mode Dinas Luar,
/// isian wajib keterangan dinas luar lengkap (DL-03).
bool canSubmitClock({
  required ClockPhase phase,
  required bool isFieldDuty,
  required bool fieldDutyComplete,
}) => phase == ClockPhase.ready && (!isFieldDuty || fieldDutyComplete);

/// Lokasi palsu (SEC-02) memblokir absen, kecuali pemeriksaan integritas
/// dimatikan untuk pengembangan (Env.skipIntegrityCheck).
bool blocksMockedLocation({required bool isMocked, required bool skipIntegrityCheck}) =>
    isMocked && !skipIntegrityCheck;
