# Laporan: Dukungan Mobile untuk Keputusan Pemilik 18 Nov 2026

Branch: `feat/mobile-support` (dari `refactor`, **belum di-push**, belum di-merge).
Permintaan dari sesi web-e5. Kontrak acuan: `web/docs/prompt-backend-mobile.md` bagian A, C, F.
Kontrak final dari api-68 belum diterima. Bila nanti berbeda, kontrak api-68 yang diikuti.

## Ringkasan

| # | Permintaan | Status |
|---|---|---|
| 1 | Casual tanpa saldo cuti; `leave-summary` versi baru | Selesai |
| 2 | `GET /mobile/leave-types` dipakai form pengajuan | Selesai |
| 3 | Header `X-Pending-Events` di setiap request | Selesai |
| 4 | Layanan mandiri mengikuti `capabilities.can_self_service` | Sudah begitu sejak awal, tidak ada perubahan |

## 1. Izin & Cuti tanpa saldo

- Entity `LeaveSummary` sekarang berisi: `year`, `leaveDaysUsed`, `permitDaysUsed`, `pendingDays`, `byType`
  (`LeaveTypeTotal{name, days, hours}`), `permitsThisMonth`, `minNoticeDays`. `annualQuota`, `annualUsed`, dan
  `annualRemaining` dihapus.
- Layar Izin & Cuti: kartu "Sisa Cuti Tahunan" diganti kartu **"Akumulasi Izin & Cuti {tahun}"**. Isinya hari cuti,
  hari izin, rincian per jenis, hari yang menunggu, dan jumlah izin bulan ini.
- Form Cuti: banner sisa cuti dan peringatan "melebihi sisa cuti" dihapus. Peringatan H-3 tetap ada.
- Detail Persetujuan (atasan): mock tidak lagi mengirim `leave_balance_before/after`, jadi kartu "Sisa cuti" tidak
  tampil. Kode aplikasi tidak diubah karena kartu itu sudah otomatis tersembunyi bila field kosong.

## 2. Jenis izin & cuti dari server

- Entity baru `LeaveType` dengan aturan `attachmentRequired(days)`, `allowsAttachment`, dan `attachmentHint`.
  Repository punya `types()`, provider-nya `leaveTypesProvider`.
- Konstanta `permitTypes`/`leaveTypes` dan fungsi `needsDoctorLetter` dihapus. Validasi `validateLeaveSubmission`
  sekarang mengikuti jenisnya:
  - satuan `workday` dihitung Senin–Jumat, `day` dihitung hari kalender, `hour` memakai jam mulai–selesai;
  - lampiran mengikuti `none`/`optional`/`required`/`required_over_days`.
- Form Izin: chip jenis dari server. **Switch "Izin sepanjang hari" dihapus**: per jam atau per hari kini ditentukan
  oleh `unit`. Kolom lampiran disembunyikan untuk jenis `none`.
- Form Cuti: dropdown jenis dari server, dan label durasi mengikuti satuan.
- Bila tidak ada jenis aktif, form menampilkan pesan dan tombol Kirim nonaktif.
- `POST /mobile/leave-requests` mengirim `leave_type_id`. Field `kind` dan `type` (nama) tetap dikirim agar kompatibel.

## 3. Header `X-Pending-Events`

- `PendingEventsInterceptor` (`lib/core/api_client.dart`) dipasang di kedua Dio: yang ber-token dan yang polos
  (login/refresh). Hitungannya dari `LocalDb.countUnsentAttendance()`, yaitu baris antrean yang statusnya bukan
  `rejected` (sama dengan aturan `unsentOf`).
- Bila antrean tidak terbaca, header tidak dikirim dan request tetap jalan.
- Sinkron di background (workmanager) memakai Dio yang sama, jadi header ikut terkirim.
- Mock mencatat header per akun di `MockDb.pendingEvents`.

## Mock & dokumen

- `lib/mock/mock_leave.dart`:
  - `mockLeaveTypes` meniru seed F1 (Cuti Melahirkan nonaktif);
  - `GET /mobile/leave-types` mengembalikan jenis yang aktif saja;
  - `leave-summary` versi baru;
  - `POST` memvalidasi jenis, satuan, dan lampiran.
- `lib/mock/mock_server.dart` dan `mock_db.dart` mencatat `X-Pending-Events`.
- `docs/API-MOBILE.md`: aturan header, endpoint baru, bagian "Izin & cuti", dan catatan `leave_balance_*`.

## Verifikasi

- `flutter analyze` bersih, dan `dart run tool/check_imports.dart` lulus.
- Unit dan widget test **yang terkait lulus**: 45 tes di `test/features/leave` dan `test/core`.
  - **Seluruh suite (±310 tes) belum selesai**: run pertama macet tanpa CPU dan saya hentikan; run kedua dihentikan
    Claude Code karena memori sistem hampir habis. Jalankan ulang besok: `flutter test`.
  - Tes yang diperbarui atau baru:
    - `submit_leave_request_test`, `leave_repository_impl_test`, `leave_screen_test` (diperbarui);
    - `leave_mapper_test`, `permit_request_screen_test`, `test/core/pending_events_interceptor_test` (baru).
- **E2E (Maestro/Patrol) belum dijalankan** karena tidak ada emulator yang menyala. Sudah dicek dengan membaca alurnya:
  - `.maestro/03_ajukan_cuti.yaml` memakai jenis pertama (Cuti Tahunan, H+3, lampiran opsional), jadi seharusnya tetap lulus;
  - `patrol_test/leave_permit_test.dart` memakai jenis pertama Sakit 1 hari tanpa lampiran, jadi seharusnya tetap lulus.

  Jalankan besok: `maestro --device emulator-5554 test .maestro/` dan
  `patrol test -t patrol_test/leave_permit_test.dart --dart-define-from-file=env/dev.json`.

## Hal yang perlu diputuskan atau diselaraskan dengan api-68

1. **`by_type[].hours`**: aplikasi membaca `hours` bila ada (opsional). Tanpa field ini, izin per jam tampil "0 hari".
   Usul: tambahkan `hours` ke kontrak (rekap web F5 sudah punya `hours`).
2. **`POST /mobile/leave-requests`**: kontrak belum menyebut `leave_type_id`. Aplikasi mengirimnya bersama
   `kind`/`type`. Usul: server memakai `leave_type_id` dan menolak 422 bila jenis tidak aktif.
3. **Detail persetujuan atasan**: sebaiknya tidak lagi mengirim `leave_balance_before/after`. Bila atasan perlu melihat
   akumulasi karyawan (seperti `leave_accumulation` di web F4), perlu field baru. Belum dibuat.
4. Durasi `workday` di HP masih Senin–Jumat (perkiraan). Server tetap menghitung dari jadwal.

## Penyesuaian ke kontrak final backend (20 Nov 2026)

Acuan: `api/docs/laporan-mobile-support.md` bagian 5. Hasil pengecekan terhadap kode backend:

1. **`GET /mobile/work-locations`: `id` berupa UUID (string).** Aplikasi sebelumnya membaca `id as int`, sehingga
   layar absen akan gagal memuat lokasi. `WorkLocation.id` sekarang `String`, dan koordinat boleh angka atau string.
2. **`GET /mobile/work-group` bisa `null`** (karyawan bukan anggota regu). Sebelumnya aplikasi akan error, sekarang
   menampilkan "Anda belum terdaftar di kelompok kerja (regu)."
3. **`stage` pada pengajuan**: kartu riwayat menampilkan "Menunggu Admin SDM" bila `stage = pending_hr`, dan
   "Menunggu atasan" untuk yang lain. Mock mengirim `stage` juga.
4. **`POST /mobile/notifications/read`**: "Tandai semua dibaca" sekarang tersimpan di server. Tampilan langsung
   berubah, lalu dikembalikan bila server menolak. Mock meniru endpoint ini.
5. **Login** mengirim `platform` dan `os_version`. `app_version` belum dikirim karena butuh dependency baru
   (`package_info_plus`).
6. `env/local.json` baru: `USE_MOCK=false`, API `http://10.0.2.2:8000/api/v1`, fake GPS di lokasi demo.
   Jalankan dengan `flutter run --dart-define-from-file=env/local.json`.

Sudah sesuai tanpa perubahan:

- `leave-summary`: field tambahan `permit_hours_used` dan `attachment_max_mb` diabaikan dengan aman.
- `leave-types` dan `leave_type_id`.
- Header `X-Pending-Events`.
- Approvals tanpa `leave_balance_*`.
- Jadwal dengan `shift_code: null`.
- `today.shift = null`.
- Kode error baru tampil lewat `message` dari server (pesan sudah berbahasa Indonesia).
- `device_unbound` / `token_invalid` menghasilkan 401. Aplikasi mencoba refresh; bila refresh gagal, sesi berakhir
  dan pengguna kembali ke layar login.

Belum dipakai (fitur tambahan, tidak membuat aplikasi rusak):

- `leave_accumulation` di detail persetujuan;
- `attachment_url` dan unduh lampiran persetujuan;
- PDF slip (`pdf_url`, `/payslips/{period}/pdf`);
- pemeriksaan ukuran lampiran sebelum unggah (`attachment_max_mb`);
- `note_for_employee`.

Tes: `flutter analyze` bersih, `check_imports` lulus. Tes folder locations, organization, leave, approval,
attendance, notifications, home, dan auth lulus (total 223 tes).

## Uji emulator terhadap backend asli (20 Nov 2026, 21.35–22.00 WIB)

Lingkungan: emulator-5554, `env/local.json` (USE_MOCK=false, `http://10.0.2.2:8000/api/v1`, fake GPS di lokasi demo),
APK debug dari commit 0861433. Akun: uji.casual dan uji.atasan. Uji dijalankan dengan Maestro.

| # | Langkah | Hasil |
|---|---|---|
| 1 | Login uji.casual, beranda | **Berhasil.** Shift "Demo Mobile Pagi · 07.00–17.00" tampil. Chip NIK kosong (diperbaiki, lihat di bawah). |
| 2 | Absen masuk + mood + curhat bernama (online) | **Ditolak server** `outside_window` ("Di luar jendela absen masuk shift."), karena uji jalan pukul 21.39 sedangkan masuk hanya sampai 17.00. Aplikasi menampilkan penolakan dengan benar. Mood/curhat ikut ditolak, jadi tidak tersimpan. |
| 2b | Absen masuk + curhat **anonim** (offline) | Tersimpan di antrean, lalu tersinkron. **BUG APLIKASI** (diperbaiki): `device_time` dikirim tanpa offset, sehingga server mencatat 21.42 WIB sebagai 04.42 tanggal 21 Nov dan **menerimanya** sebagai absen masuk palsu. api-78 sudah menghapus data itu dan menambah pengaman di server. |
| 3 | Izin Sakit (1 hari) dan Cuti Tahunan (23 Nov, H+3) | **Berhasil.** Jenis dari server tampil, banner lampiran Sakit tampil. Kartu Akumulasi: menunggu 2 hari, izin bulan ini 1 kali. |
| 4 | Catat lembur 20 Nov 16.00–18.00 | **Berhasil** (status Menunggu). Catatan backend: lembur tumpang tindih dengan shift (selesai 17.00) tetap diterima. |
| 5 | Mode offline | **Berhasil sebagian.** Mode pesawat, absen tersimpan "Menunggu sinyal", jaringan dinyalakan, tersinkron otomatis. Absen pulang tidak bisa diuji karena belum ada absen masuk hari itu. Hasil sinkron memperlihatkan bug di 2b. |
| 6 | Logout, login uji.atasan, absenkan bawahan, persetujuan | Login **berhasil**. Absenkan ACEP MAULANA: masuk **ditolak** `outside_window` (benar), pulang **diterima** (tanda "oleh atasan"). Persetujuan: 3 pengajuan uji.casual (izin, cuti, lembur) **disetujui**, lalu diteruskan ke Admin SDM. **BUG APLIKASI** (diperbaiki): lembur tampil sebagai "Izin Lembur" berlabel "Izin" dan tidak dihitung di ringkasan. |
| 7 | Riwayat, jadwal, notifikasi (uji.atasan) | **Berhasil.** Riwayat kosong (benar). Jadwal 20–30 Nov "DM" dan tanggal tanpa jadwal tampil "–" (Libur). Tiga notifikasi pengajuan tampil, dan "Tandai semua dibaca" tersimpan di server (setelah dibuka ulang tetap 0 belum dibaca). |

Data yang tersisa untuk uji web:

- **Verifikasi Pengajuan**: 3 pengajuan uji.casual berstatus `pending_hr`.
- **Absen Bertanda**: 1 absen pulang ACEP MAULANA oleh atasan, 20 Nov 21.54.

Belum ada absen mood/curhat yang **diterima**. Semua absen masuk hari ini ditolak karena di luar jendela, dan absen
offline yang sempat diterima sudah dihapus. Uji absen dengan mood/curhat perlu diulang besok mulai pukul 04.00.

Perbaikan aplikasi dari uji ini:

- `1d40c6b`: `device_time` dikirim dengan offset (`Fmt.apiDateTime`), dan antrean lama ditulis ulang saat dikirim.
- `0e5a806`: persetujuan membedakan Cuti/Izin/Lembur/Dinas Luar (badge, judul, ringkasan `pending_overtime` /
  `pending_field_duty`). Karyawan tanpa NIK menampilkan "No. Reg …".

Kedua perbaikan lulus unit/widget test, tapi **belum diverifikasi di emulator**. Pemasangan ulang APK gagal dengan
`INSTALL_FAILED_INSUFFICIENT_STORAGE`: sisa ruang sekitar 486 MB, sedangkan APK debug 212 MB. Uninstall tidak dilakukan
karena akan mengganti `device_id`, sehingga kedua akun demo kena `device_bound` sampai Admin melepas ikatan HP.

Temuan untuk backend (dikirim ke api-78):

- `today.shift.checkin_close` = mulai + toleransi (07.10), tetapi server menerima absen masuk sampai selesai shift
  (17.00). Aplikasi menampilkan "Jendela absen masuk 04.00 – 07.10", yang menyesatkan. Perlu disepakati apakah field
  itu batas tepat waktu atau batas jendela.
- Lembur yang tumpang tindih dengan jam shift diterima.

Keduanya sudah diperbaiki api-78 (commit 5cc1c95):

- `checkin_close` kini berarti selesai shift, dan ada field baru `on_time_until`.
- Lembur yang tumpang tindih dengan shift ditolak 422 `overlap_shift`.

Aplikasi sudah disesuaikan:

- Layar absen menampilkan "Jendela absen masuk 04.00 – 17.00" dan baris baru "Tepat waktu sampai 07.10".
- Jadwal menampilkan "Tepat waktu sampai … · toleransi … mnt".
- Mock ikut diubah.
- Pesan `overlap_shift` tampil apa adanya dari server.

## Lanjutan uji emulator (20 Nov 2026, 22.10–22.25 WIB)

- **Aplikasi di emulator sempat terhapus.** Penyebabnya pemasangan ulang yang gagal karena storage penuh. ID perangkat
  pun berganti, sehingga login ditolak `device_bound`. api-78 melepas ikatan HP uji.casual dan uji.atasan, lalu APK
  baru dipasang bersih.
- **Tampilan "Jadwal Minggu Ini" di beranda diperbaiki** (e53802d, permintaan pemilik).
  - Sebelumnya tujuh kolom dipaksa muat satu baris, sehingga nama shift panjang dari server ("Demo Mobile Pagi",
    "Tanpa jadwal") membungkus dan bertumpuk di chip.
  - Kini setiap hari berupa kartu dengan lebar tetap (88 dp) yang bisa digeser ke samping. Hari ini otomatis terlihat
    dan berlabel "Hari ini".
  - Chip berisi kode shift ("DM") atau "Libur". Jam shift ("07.00–17.00") atau keterangan ("Tanpa jadwal", nama hari
    libur) ditulis di bawahnya, maksimal 2 baris.
  - Sudah diverifikasi di emulator dengan data asli.
- **Jendela absen** tampil "04.00 – 17.00" dengan baris "Tepat waktu sampai 07.10". Diverifikasi di emulator.
- **Perbaikan zona waktu terverifikasi.** Absen masuk offline pukul 22.20 tersinkron dan ditolak `outside_window`
  dengan jam yang benar. Sebelumnya absen semacam ini diterima sebagai jam 05.20 hari berikutnya.
- **Bug baru diperbaiki** (7f56a43): tombol Back dari halaman hasil absen dan dari "Absen Tertunda" (dibuka dari
  halaman hasil) menutup aplikasi, karena `context.go` mengganti seluruh tumpukan halaman. Kini halaman hasil
  menggantikan layar absen, dan Absen Tertunda dibuka di atas beranda.
- **Belum diuji:**
  - lembur yang tumpang tindih dengan shift (`overlap_shift`);
  - perbaikan Back di emulator;
  - label lembur di Persetujuan pada APK baru.

  Server API :8000 dihentikan Claude Code karena memori PC kritis. Lanjutkan setelah pemilik menjalankan
  `php artisan serve --port=8000` dari terminalnya sendiri.

Setelah server dinyalakan lagi (22.27 WIB):

- **Lembur tumpang tindih** dengan shift (20 Nov 16.00–18.00) ditolak dan pesan server tampil di form: "Lembur
  tumpang tindih dengan shift hari itu (07:00–17:00). Lembur dimulai setelah shift selesai." Saran UX: jam bawaan
  form (16.00–18.00) sebaiknya mulai dari jam selesai shift hari itu, supaya tidak langsung bentrok. Belum diubah.
- **Label persetujuan** terverifikasi di emulator (login uji.atasan): "Lembur · 2 jam", "Cuti Tahunan · 1 hari",
  dan "Izin Sakit · 1 hari".
- Chip beranda uji.casual menampilkan "No. Reg 7530".
- **Perbaikan Back (7f56a43) belum terpasang** di emulator. Update APK di tempat gagal lagi
  (`INSTALL_FAILED_INSUFFICIENT_STORAGE`, sisa sekitar 700 MB, APK 212 MB). Aplikasi lama dibiarkan, tidak di-uninstall,
  agar ikatan HP akun demo tidak hilang lagi.

## Koordinasi

- design-aa sudah memperbarui `hr-mobile-login.figcraft` sesuai kode (cadangan: `design/hr-mobile-login.backup-2026-11-18b.figcraft`).
  Frame baru: "Pengajuan Izin – per Jam" dan "Pengajuan Izin – Belum Ada Jenis Aktif". Kartu sisa cuti dihapus dari
  Detail/Tolak Persetujuan. Ada satu beda kecil: desain menampilkan "belum ada jenis aktif" sebagai banner, sedangkan
  aplikasi memakai EmptyView (ikon + teks). Ini tidak diubah. Field jam di aplikasi sudah memakai ikon jam.
- Kontrak final api-68 belum diterima saat laporan ini ditulis.
