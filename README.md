# Absensi Mestakara — Aplikasi Mobile (Flutter)

Aplikasi absensi karyawan Casual Agrowisata Mestakara: absen GPS dengan dukungan
offline, mood & curhat harian, absen bawahan oleh atasan, serta layanan mandiri
tahap 2 (upah, lembur, izin & cuti, dinas luar, persetujuan).

- PRD: `design/PRD-Aplikasi-Absensi-Mobile-v0.3.docx`
- Desain: `design/hr-mobile-login.figcraft`
- Backend: `apps/mestakara-hr/api` (Laravel). Endpoint `/api/v1/mobile/*` **belum ada**,
  sementara dijawab oleh **server mockup** di `lib/mock/` (lihat bagian Mockup).

---

## 1. Menjalankan

```bash
flutter pub get
flutter run --dart-define-from-file=env/dev.json       # pengembangan (mockup aktif)
flutter run --dart-define-from-file=env/staging.json   # server staging
flutter build apk --dart-define-from-file=env/prod.json
```

Isi file `env/*.json`:

| Kunci | Arti |
|---|---|
| `API_BASE_URL` | Alamat API Laravel, mis. `https://.../api/v1` (staging & prod masih `GANTI-...`) |
| `USE_MOCK` | `true` = semua request dijawab mockup di HP, tanpa server |
| `SKIP_INTEGRITY_CHECK` | `true` = lewati cek root/emulator (hanya dev, agar bisa absen di emulator) |
| `USE_FAKE_GPS` | `true` = GPS diganti titik tetap dekat Kebun Blok A (hanya dev) |

### Akun contoh (mode mockup, kata sandi `123456`)

| Login | Jenis pengguna | Yang bisa dicoba |
|---|---|---|
| `siti.rahma` | Karyawan Casual | Absen sendiri, mood & curhat, riwayat, jadwal, upah, lembur, izin & cuti |
| `dewi.lestari` | Casual + atasan | Semua di atas + Absenkan Bawahan + Persetujuan |
| `budi.santoso` | Karyawan Tetap + atasan | Hanya absenkan bawahan |
| `rudi.hartono` | PKWT tanpa bawahan | Beranda "tidak ada fitur absen" |
| `hp.lain` | — | Login ditolak: akun terikat ke HP lain |

Mencoba **mode offline**: menu Profil → kartu "Mode Mockup" → nyalakan *Simulasi offline*.
Absen akan masuk antrean, lalu terkirim otomatis saat simulasi dimatikan
(atau tekan *Kirim Sekarang* di layar Absen Tertunda).

---

## 2. Struktur folder

```
lib/
  main.dart                 Titik awal aplikasi
  app/
    env.dart                Konfigurasi dari env/*.json
    router.dart             DAFTAR SEMUA HALAMAN (satu tempat)
    main_shell.dart         Menu bawah; tab menyesuaikan kemampuan pengguna
    app.dart                MaterialApp + pemicu sinkron otomatis
    theme.dart              Warna (AppColors) & gaya teks (AppText)
  core/
    api_client.dart         Dio: token Bearer, refresh otomatis, ApiException
    token_storage.dart      Token di secure storage
    local_db.dart           SQLite: antrean absen + cache offline (cachedFetch)
    connectivity.dart       Status online/offline
    formatters.dart         Format tanggal, jam, rupiah (Fmt)
    platform/               Identitas HP & cek integritas (root, emulator)
  mock/                     SERVER MOCKUP — satu file per fitur
  shared/widgets/           Komponen UI umum (AppCard, AppButton, StatusPill, ...)
  features/
    auth/                   Login, sesi, kemampuan pengguna
    home/                   Beranda
    attendance/             Absen sendiri, antrean offline, sinkron, riwayat
    locations/              GPS & pengecekan area
    wellbeing/              Mood & curhat
    proxy_attendance/       Absenkan bawahan
    schedule/               Jadwal shift
    notifications/          Notifikasi & pengingat lokal
    profile/                Profil, ganti kata sandi, data diri
    payroll/ overtime/ leave/ field_duty/ approval/ organization/   (tahap 2)
```

Setiap fitur memakai pola yang sama:

```
features/<fitur>/
  <fitur>_models.dart   Model data + fromJson (ditulis tangan, tanpa code-gen)
  <fitur>_api.dart      Fungsi pemanggil API + FutureProvider
  screens/              Layar
```

Tidak ada *code generation* (freezed / riverpod_generator / drift). Semua kode
yang dijalankan bisa dibaca dan diubah langsung.

---

## 3. Alur penting

**Login** → `AuthApi.login` simpan token → `sessionProvider` berubah → `router.dart`
mengarahkan ke `/home`. Saat access token habis (401), `api_client.dart` menukar
refresh token lalu mengulang request. Jika refresh gagal → kembali ke login dengan
pesan "absen tertunda tetap aman".

**Absen sendiri** (`features/attendance/presentation/clock_controller.dart` +
use case `domain/usecases/submit_clock.dart`):
cek integritas HP → ambil GPS terbaik → cek area (pratinjau) → mood & curhat →
simpan ke antrean SQLite → kirim bila online → layar hasil.

**Antrean offline** (`attendance/data/attendance_queue_local_data_source.dart` +
use case `domain/usecases/sync_queue.dart`; workmanager di
`presentation/background_sync.dart`): absen selalu
disimpan dulu, baru dikirim. Dihapus dari HP hanya setelah server menerima.
Sinkron dipicu saat koneksi kembali, aplikasi dibuka, tiap 15 menit, dan tombol
*Kirim Sekarang*.

---

## 4. Mockup & beralih ke backend asli

`lib/mock/mock_server.dart` dipasang sebagai pengganti jaringan Dio saat
`USE_MOCK=true`. Kode layar tidak tahu bahwa yang menjawab adalah mockup.

- **Beralih ke backend asli**: set `USE_MOCK=false` dan `API_BASE_URL` di file env.
  Tidak ada kode lain yang perlu diubah, selama backend mengikuti bentuk JSON yang sama.
- **Bentuk JSON** yang diharapkan aplikasi = isi file `lib/mock/mock_<fitur>.dart`.
  Daftarnya ada di [`docs/API-MOBILE.md`](docs/API-MOBILE.md) — berikan ke tim backend.
- **Menambah endpoint mockup**: tambah `MockRoute('GET', '/mobile/xxx', fungsi)` di
  file `mock_<fitur>.dart` yang sesuai.

---

## 5. Cara menambah / mengubah

| Ingin… | Ubah file |
|---|---|
| Ganti warna / font | `lib/app/theme.dart` |
| Ubah splash screen | animasi: `lib/features/auth/presentation/screens/splash_screen.dart` (urutan waktu dijelaskan di komentar atas). Durasi minimal & langkah progres: `_minSplashDuration` dan `StartupStep` di `lib/features/auth/presentation/auth_providers.dart`. Splash bawaan Android/iOS (`flutter_native_splash.yaml` + gambar di `assets/splash/`) harus **sama persis** dengan bingkai pertama splash Flutter (latar `#0F2820`, kotak logo 96dp di tengah layar); setelah diubah jalankan `dart run flutter_native_splash:create` |
| Versi aplikasi | `version:` di `pubspec.yaml` **dan** `Env.appVersion` di `lib/app/env.dart` |
| Ganti ikon aplikasi | ekspor ulang dari FigCraft (halaman "App Icon – Final V6", hasil di `design/app-icon/`), lalu salin: `AppIcon-iOS-1024.png` → `assets/icon/icon.png`, `AppIcon-Android-Adaptive-Foreground.png` → `assets/icon/icon_foreground.png`, `AppIcon-Android-Adaptive-Background.png` → `assets/icon/icon_background.png`; jalankan `dart run flutter_launcher_icons` |
| Ganti logo di dalam aplikasi | mark Mestakara (belah ketupat) ada di `assets/images/mestakara_mark.png`, dipakai di login & splash. Gambar splash native (`assets/splash/`) juga berisi mark ini; jika diganti, buat ulang gambarnya lalu `dart run flutter_native_splash:create`. Ikon notifikasi (siluet putih) ada di `android/app/src/main/res/drawable-*/ic_notification.png` |
| Warna ikon status bar | aplikasi edge-to-edge (`main.dart`); ikon status bar & bar navigasi otomatis: ikon putih di atas `GreenHeader`/`DarkSurface`, gelap di tempat lain (`AppStatusBar` di `lib/app/theme.dart`). Kartu gelap baru → bungkus dengan `DarkSurface` |
| Tambah halaman | buat layar di `features/<fitur>/screens/`, lalu tambah `GoRoute` di `lib/app/router.dart` |
| Tambah menu di Beranda | `_services()` di `lib/features/home/home_screen.dart` |
| Ubah tab menu bawah | `_tabsFor()` di `lib/app/main_shell.dart` |
| Tambah field dari API | model `<fitur>_models.dart` (`fromJson`) + mockup `mock_<fitur>.dart` |
| Ubah aturan cek area | `LocationsApi.checkArea` di `features/locations/locations_api.dart` |
| Tambah kolom SQLite | `lib/core/local_db.dart` (naikkan `_version`, tulis `_onUpgrade`) |

---

## 6. Belum dikerjakan (butuh kunci/akun dari tim)

- **freerasp + Play Integrity** (SEC-07): saat ini `BasicDeviceIntegrity` (cek su & emulator).
  Ganti di `lib/core/platform/device_integrity.dart`.
- **Sentry** (crash): lihat `TODO(sentry)` di `lib/main.dart`.
- **Firebase Cloud Messaging** (NOTIF-02/03/04): push dari server.
- **Font offline**: Plus Jakarta Sans & Fraunces diunduh `google_fonts` saat pertama
  online lalu disimpan. Agar tersedia sejak awal tanpa internet, letakkan file `.ttf`
  di `assets/google_fonts/` (lihat dokumentasi paket google_fonts).
- Alamat staging/produksi di `env/staging.json` & `env/prod.json`.
- Tautan aplikasi absen Tetap/PKWT: `permanentStaffAppUrl` di `lib/features/home/home_widgets.dart`.
- Unduh slip PDF (PAY-04): menunggu endpoint PDF + paket `path_provider` & `open_filex`.
- Unggah lampiran surat tugas dinas luar: saat ini hanya nama file yang dikirim.
- Membuka lampiran di layar persetujuan; lembur & dinas luar belum masuk daftar persetujuan.
- Durasi cuti dihitung Senin–Jumat, belum dari jadwal shift.
- Saat offline, hanya halaman pertama daftar bawahan per filter yang tersimpan di HP.

## 7. Pengujian

| Jenis | Lokasi | Jalankan |
|---|---|---|
| Unit & widget | `test/` (struktur mengikuti `lib/`, mock pakai `mocktail`) | `flutter test` |
| End-to-end Patrol (Dart) | `patrol_test/` | `patrol test -d emulator-5554 --dart-define-from-file=env/dev.json` |
| Regresi Maestro (YAML, kotak hitam) | `.maestro/` | `maestro test .maestro/` |
| Aturan import antar-lapisan | `tool/check_imports.dart` | `dart run tool/check_imports.dart` |

- Maestro & Patrol butuh emulator yang menyala dan `adb` di PATH
  (`%LOCALAPPDATA%\Android\Sdk\platform-tools`).
- Maestro memakai APK yang sudah terpasang:
  `flutter build apk --debug --dart-define-from-file=env/dev.json` lalu `adb install -r ...`.
  `patrol test` menghapus aplikasi setelah selesai, jadi pasang ulang sebelum Maestro.
- Server MCP `maestro` dan `patrol` terdaftar di `.mcp.json` untuk Claude Code.

## 8. Catatan build Android (mesin pengembang)

- `android/build.gradle.kts` memaksa compileSdk 37 versi `android-37.0` karena SDK 37 di
  mesin ini terpasang dengan nama itu. Hapus blok tersebut bila SDK sudah terpasang sebagai `android-37`.
- `android/gradle.properties`: `kotlin.incremental=false` (project di drive E:, pub cache di C:).
- `ndkVersion` di `android/app/build.gradle.kts` disetel ke NDK yang terpasang (30.0).
