/// Konfigurasi lingkungan (dev / staging / prod).
///
/// Nilai dibaca dari file `env/<nama>.json` saat menjalankan aplikasi:
///   flutter run --dart-define-from-file=env/dev.json
///
/// Untuk menambah konfigurasi baru:
///   1. Tambah kunci di semua file `env/*.json`.
///   2. Tambah satu baris `static const` di bawah ini.
class Env {
  /// Versi aplikasi yang ditampilkan (splash, profil).
  /// Samakan dengan `version:` di pubspec.yaml setiap rilis.
  static const appVersion = '1.0.0';

  /// Nama lingkungan: dev, staging, atau prod.
  static const appEnv = String.fromEnvironment('APP_ENV', defaultValue: 'dev');

  /// Alamat API backend Laravel (mestakara-hr/api).
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  /// true = semua request ke /mobile/* dijawab oleh data contoh di folder
  /// `lib/mock/`. Matikan (false) bila endpoint backend sudah siap.
  static const useMock = bool.fromEnvironment('USE_MOCK', defaultValue: true);

  /// true = pemeriksaan root/emulator/lokasi palsu dilewati.
  /// HANYA untuk pengembangan di emulator. Wajib false di staging & prod.
  static const skipIntegrityCheck = bool.fromEnvironment(
    'SKIP_INTEGRITY_CHECK',
    defaultValue: false,
  );

  /// true = posisi GPS diganti titik tetap di dekat Kebun Blok A.
  /// HANYA untuk mencoba alur absen di emulator/desktop.
  static const useFakeGps = bool.fromEnvironment(
    'USE_FAKE_GPS',
    defaultValue: false,
  );

  static bool get isProd => appEnv == 'prod';
}
