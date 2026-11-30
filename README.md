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

File `env/*.json` dan `android/app/google-services.json` tidak masuk git.
Saat pertama clone, salin templatnya lalu sesuaikan isinya:

```bash
cp env/dev.example.json env/dev.json
cp env/staging.example.json env/staging.json
cp env/prod.example.json env/prod.json
# google-services.json: unduh dari Firebase Console (proyek mestakara-hr)
```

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
    providers.dart          COMPOSITION ROOT: provider lintas fitur (lihat di bawah)
    router.dart             DAFTAR SEMUA HALAMAN (satu tempat)
    main_shell.dart         Menu bawah; tab menyesuaikan kemampuan pengguna
    app.dart                MaterialApp + pemicu sinkron otomatis
    theme.dart              Warna (AppColors) & gaya teks (AppText)
  core/
    domain/                 Result (Ok/Err) & Failure — Dart murni
    data/guard.dart         guard(): exception → Failure (satu-satunya tempat)
    api_client.dart         Dio (dioProvider): token Bearer, refresh otomatis
    token_storage.dart      Token di secure storage
    local_db.dart           SQLite: antrean absen + cache offline (cachedFetch)
    connectivity.dart       Status online/offline
    formatters.dart         Format tanggal, jam, rupiah (Fmt)
    platform/               Identitas HP & cek integritas (root, emulator)
  mock/                     SERVER MOCKUP — satu file per fitur
  shared/                   Dipakai >1 fitur
    widgets/                Komponen UI umum (AppCard, AppButton, StatusPill, AsyncView, ...)
    labels/                 Teks tampilan entity milik bersama (mis. LeaveRequest)
    data/                   Mapper JSON entity milik bersama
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

### Arsitektur: Domain – Data – Presentation

Setiap fitur terdiri dari tiga lapisan dengan nama file yang sama
(contoh lengkap: `features/leave/`):

```
features/<fitur>/
  domain/                         Dart murni: tanpa Flutter, Dio, Riverpod, JSON
    <fitur>_entities.dart         Entity (class biasa, ditulis tangan)
    <fitur>_repository.dart       Kontrak repository; semua method → Future<Result<T>>
    usecases/                     Aturan bisnis (hanya bila ada, lihat bagian 5)
  data/
    <fitur>_mapper.dart           JSON ⇄ entity (satu-satunya tempat nama kolom API)
    <fitur>_remote_data_source.dart  Panggilan Dio (+ cachedFetch); boleh melempar exception
    <fitur>_repository_impl.dart  Implementasi repository: tiap method = guard(...)
                                  + provider DI (<fitur>RepositoryProvider)
  presentation/
    <fitur>_providers.dart        FutureProvider / Notifier / aksi untuk layar
    <fitur>_labels.dart           Teks tampilan (extension pada entity/enum)
    screens/                      Layar
    widgets/                      Widget khusus fitur
```

Aturan lapisan (diperiksa `dart run tool/check_imports.dart`):

1. `domain/` hanya boleh import `dart:*`, paket Dart murni yang diizinkan
   (`latlong2`), dan file `domain/` lain (termasuk `lib/core/domain/`).
2. Sebuah fitur hanya boleh import `domain/` milik fitur lain. Butuh provider
   atau implementasi fitur lain → ambil lewat `lib/app/providers.dart`.
3. `data/` tidak boleh import `presentation/`.
4. Isi `features/<fitur>/` hanya folder `domain/`, `data/`, `presentation/`.

**Result & Failure.** Repository tidak pernah melempar exception: semua
kegagalan dibungkus `Err(Failure)` oleh `guard()` (`lib/core/data/guard.dart`).
Jenis `Failure`: `NetworkFailure`, `UnauthorizedFailure`, `ServerFailure`
(pesan & kode dari backend), `ValidationFailure` (dari use case),
`UnexpectedFailure`. Di layar:

```dart
switch (await ref.read(leaveActionsProvider).submit(isian)) {
  case Ok():                  showMessage(context, 'Pengajuan terkirim.');
  case Err(:final failure):   showMessage(context, failure.message, error: true);
}
```

Di `FutureProvider` pakai `(await repo.xxx()).valueOrThrow`; `AsyncView`
menampilkan pesan `Failure` beserta tombol coba lagi.

**`lib/app/providers.dart` (composition root).** Tempat merangkai provider
lintas fitur: sesi login (`sessionProvider`, `currentUserProvider`), antrean
absen (`queueProvider`), jadwal (`sharedScheduleRepositoryProvider`), pengingat
(`reminderSchedulerProvider`), GPS, sinkron, dsb. File di `lib/app/` boleh
import lapisan mana pun; fitur pemakai cukup import file ini + `domain/` fitur
pemilik. Di tes, provider ini di-*override* seperti provider lain.

**`lib/shared/`** berisi kode yang dipakai lebih dari satu fitur tapi bukan
domain: widget umum, label & mapper entity milik bersama (mis. `LeaveRequest`
dipakai fitur izin & cuti dan persetujuan).

Tidak ada *code generation* (freezed / riverpod_generator / drift / get_it).
DI dan state memakai Riverpod biasa. Semua kode yang dijalankan bisa dibaca
dan diubah langsung.

---

## 3. Alur penting

**Login** → `sessionProvider.notifier.login` (use case `Login`) simpan token → `sessionProvider` berubah → `router.dart`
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
| Tambah halaman | buat layar di `features/<fitur>/presentation/screens/`, lalu tambah `GoRoute` di `lib/app/router.dart` |
| Tambah menu di Beranda | aturan tampil: `homeServices()` di `lib/features/home/domain/usecases/service_menu.dart`; teks, ikon, warna, tujuan: `HomeServiceLabels` di `lib/features/home/presentation/home_labels.dart` |
| Ubah tab menu bawah | `_tabsFor()` di `lib/app/main_shell.dart` |
| Tampilkan toast (pesan singkat) | `showMessage(context, '...')` (sukses), `error: true` (gagal), atau `showToast(..., type: ToastType.info/warning)`; tampilan sama dengan toast web (`lib/shared/widgets/toast.dart`) |
| Tampilkan dialog / pop-up | `showConfirmDialog` (konfirmasi, `destructive: true` untuk aksi berbahaya), `showInfoDialog`, atau `AppDialog` + `showAppDialog` untuk isi khusus (`lib/shared/widgets/dialogs.dart`, mengikuti Alert Dialog design system). Jangan pakai `AlertDialog`/`SnackBar` Material langsung |
| Tambah field dari API | entity `domain/<fitur>_entities.dart` + `data/<fitur>_mapper.dart` + mockup `mock_<fitur>.dart` |
| Ubah aturan cek area | `checkArea()` di `features/locations/domain/usecases/check_area.dart` |
| Tambah kolom SQLite | `lib/core/local_db.dart` (naikkan `_version`, tulis `_onUpgrade`) |

### Kapan membuat use case

Buat file di `domain/usecases/` **hanya** bila ada aturan bisnis: validasi
sebelum kirim (`SubmitLeaveRequest`, `RecordOvertime`), alur beberapa langkah
(`SubmitClock`, `SyncQueue`), atau keputusan murni yang perlu dites
(`checkArea`, `homeServices`, `clockAction`). Aturan murni cukup berupa fungsi
top-level. Use case yang hanya meneruskan panggilan ke repository **tidak**
dibuat; provider memanggil repository langsung.

### Menambah fitur baru (langkah demi langkah)

1. **Domain** — `features/<fitur>/domain/<fitur>_entities.dart` (entity Dart
   murni) dan `<fitur>_repository.dart` (`abstract interface class`, tiap method
   mengembalikan `Future<Result<T>>`).
2. **Use case** (bila ada aturan, lihat di atas) di `domain/usecases/`.
3. **Data** — `data/<fitur>_mapper.dart` (fungsi `xxxFromJson` / `xxxToJson`),
   `data/<fitur>_remote_data_source.dart` (menerima `Dio` lewat konstruktor;
   pakai `cachedFetch(kunci, ...)` bila harus jalan offline), dan
   `data/<fitur>_repository_impl.dart` berisi `<fitur>RemoteDataSourceProvider`,
   `<fitur>RepositoryProvider`, dan implementasi yang membungkus tiap method
   dengan `guard(...)`.
4. **Presentation** — `presentation/<fitur>_providers.dart` (FutureProvider
   dengan `.valueOrThrow`, aksi yang mengembalikan `Result`),
   `presentation/<fitur>_labels.dart`, lalu `screens/` & `widgets/`.
5. Butuh data/provider fitur lain? Import `domain/` fitur itu untuk tipenya,
   dan ambil provider-nya lewat `lib/app/providers.dart` (tambahkan di sana bila
   belum ada, dengan komentar dipakai oleh siapa).
6. Daftarkan halaman di `lib/app/router.dart`, tambah endpoint mockup di
   `lib/mock/mock_<fitur>.dart` dan dokumentasinya di `docs/API-MOBILE.md`.
7. Tes di `test/features/<fitur>/` (lihat bagian 7), lalu jalankan
   `flutter analyze`, `dart run tool/check_imports.dart`, dan `flutter test`.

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
- Tautan aplikasi absen Tetap/PKWT: `permanentStaffAppUrl` di `lib/features/home/presentation/widgets/home_widgets.dart`.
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
| Aturan import antar-lapisan & struktur fitur | `tool/check_imports.dart` | `dart run tool/check_imports.dart` |

Yang dites per fitur (`test/features/<fitur>/`):

- `data/<fitur>_repository_impl_test.dart` — remote data source di-*mock*
  (`mocktail`): berhasil → `Ok`, tanpa sinyal → `NetworkFailure`, ditolak
  server → `ServerFailure` (pesan backend), data rusak → `UnexpectedFailure`.
- `domain/` — setiap use case / aturan murni, tanpa Flutter.
- `presentation/` — widget test layar dengan `ProviderScope(overrides: [...])`:
  ganti `<fitur>RepositoryProvider.overrideWithValue(mock)` dan provider lintas
  fitur (`currentUserProvider`, `queueProvider`, `isOnlineProvider`, …).
  Matikan unduhan font dengan `GoogleFonts.config.allowRuntimeFetching = false`.

Sebelum commit: `flutter analyze` (tanpa masalah), `dart run tool/check_imports.dart`
(kode keluar 0), dan `flutter test` (semua hijau).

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
