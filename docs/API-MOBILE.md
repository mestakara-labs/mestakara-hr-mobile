# Kontrak API Mobile (`/api/v1/mobile/*`)

Dokumen ini untuk tim backend (`apps/mestakara-hr/api`). Aplikasi mobile saat ini
memakai **server mockup** (`lib/mock/`). Bentuk JSON di setiap file `mock_<fitur>.dart`
adalah bentuk yang diharapkan aplikasi — jadikan acuan saat membuat endpoint asli.
Setelah endpoint siap, cukup set `USE_MOCK=false` di file env.

## Aturan umum

- Semua jawaban sukses dibungkus `{ "data": ..., "meta": ... }` (API Resource Laravel).
- Error: `{ "message": "...", "code": "kode_khusus", "data": ... }` dengan status HTTP sesuai.
- Header `Authorization: Bearer <access_token>`. Saat 401, aplikasi memanggil `/mobile/refresh` lalu mengulang request.
- Header `X-Pending-Events: <angka>` dikirim di **setiap** request (termasuk `login` dan `refresh`): jumlah absen di HP
  yang belum terkirim (status antrean `pending`/`sending`; yang sudah ditolak server tidak dihitung). Server menyimpannya ke
  `user_devices` (`pending_events_count`, `pending_reported_at`, `last_seen_at`) agar web bisa menampilkan "absen tertunda
  di HP". Bila antrean di HP tidak terbaca, header tidak dikirim (server jangan menolak request tanpa header ini).
  Mockup mencatatnya di `MockDb.pendingEvents`.
- Waktu dalam ISO 8601 (contoh `2026-11-03T07:52:18+07:00`); tanggal `yyyy-MM-dd`; bulan `yyyy-MM`.

## Daftar endpoint

| Endpoint | File mockup | Catatan |
|---|---|---|
| `POST /mobile/login` | `mock_auth.dart` | body `{login, password, device_id, device_name, platform?, os_version?}`. Akun terikat HP lain → **403** `code: device_bound` |
| `POST /mobile/refresh` | `mock_auth.dart` | body `{refresh_token, device_id}` → token baru (sliding 30 hari) |
| `POST /mobile/logout` | `mock_auth.dart` | |
| `GET /mobile/me` | `mock_auth.dart` | termasuk `capabilities: {can_clock_self, can_clock_for_subordinates, can_approve, can_self_service}` dan `device: {name, bound_at}` |
| `POST /mobile/change-password` | `mock_auth.dart` | **tambahan** (tidak ada di PRD 8.1) — AUTH-12 |
| `GET /mobile/notifications`, `POST /mobile/notifications/read` | `mock_auth.dart` | **tambahan** — daftar notifikasi; `read` body `{ids?}`, tanpa `ids` = semua |
| `GET /mobile/today` | `mock_attendance.dart` | shift hari ini, `clock_in`/`clock_out`, `month_summary`, `recent_events`. Shift: `checkin_close` = akhir jendela masuk (selesai shift), `on_time_until` = batas tepat waktu (mulai + toleransi) |
| `GET /mobile/server-time` | `mock_attendance.dart` | waktu server juga dikirim di header `x-server-time` |
| `GET /mobile/work-locations` | `mock_attendance.dart` | `[{id, name, latitude, longitude, radius_m}]`; `id` UUID (string) |
| `POST /mobile/attendance-events` | `mock_attendance.dart` | batch `{events:[...]}`, idempoten per `id`. Jawaban per absen: `{id, status: accepted\|rejected, code, message, ...}`. Kode tolak: `already_recorded`, `period_locked` |
| `GET /mobile/attendance-history?month=` | `mock_attendance.dart` | rekap + daftar harian |
| `GET /mobile/attendance-history/{date}` | `mock_attendance.dart` | **tambahan** — detail satu hari |
| `GET /mobile/schedules?from=&to=` | `mock_schedule.dart` | `{work_group, items:[...], holidays:[...]}`; item membawa `checkin_close` dan `on_time_until` seperti `today` |
| `GET /mobile/subordinates?search=&filter=&page=` | `mock_proxy.dart` | `filter`: `not_clocked_in` \| `not_clocked_out` \| `all`; `meta.counts` untuk jumlah per filter |
| `POST /mobile/subordinate-attendance-events` | `mock_proxy.dart` | batch, jawaban per bawahan `{id, employee_id, status, code, message}` |
| `GET /mobile/subordinate-attendance-events?date=` | `mock_proxy.dart` | **tambahan** — absen yang dicatat atasan (HIST-03) |
| `GET /mobile/profile` | `mock_profile.dart` | **tambahan** — data diri lengkap |
| `GET /mobile/payslips`, `GET /mobile/payslips/{period}` | `mock_payroll.dart` | tahap 2. Unduh PDF belum (PAY-04) |
| `GET /mobile/overtimes?month=`, `POST /mobile/overtimes` | `mock_overtime.dart` | tahap 2. Server menolak lembur yang tumpang tindih dengan shift hari itu: 422 `overlap_shift` |
| `GET /mobile/leave-summary` | `mock_leave.dart` | tahap 2. **Akumulasi, bukan saldo** — lihat "Izin & cuti" di bawah |
| `GET /mobile/leave-types` | `mock_leave.dart` | tahap 2, jenis izin & cuti **aktif** untuk form pengajuan |
| `GET/POST /mobile/leave-requests`, `POST .../{id}/cancel` | `mock_leave.dart` | tahap 2, POST multipart (lampiran di field `attachment`) |
| `GET /mobile/leave-substitutes` | `mock_leave.dart` | **tambahan** — pilihan pengganti cuti |
| `GET /mobile/approvals?status=`, `GET /mobile/approvals/{id}` | `mock_approval.dart` | tahap 2 |
| `POST /mobile/approvals/{id}/decision` | `mock_approval.dart` | body `{decision: approve\|reject, reason, note}` |
| `GET /mobile/work-group`, `GET /mobile/assignment-history` | `mock_organization.dart` | tahap 2; `work-group` = `null` bila bukan anggota regu |

## Isi satu absen (`events[]` pada `POST /mobile/attendance-events`)

```json
{
  "id": "uuid-dari-hp",
  "event_type": "clock_in",
  "device_time": "2026-11-03T07:52:18+07:00",
  "latitude": -6.77125, "longitude": 107.61072, "accuracy_m": 8,
  "device_id": "uuid-perangkat",
  "is_offline": false,
  "integrity": {"rooted": false, "emulator": false, "mocked_location": false, "developer_mode": false},
  "mood": "senang",
  "note": {"text": "...", "tags": ["Hari yang produktif"], "is_anonymous": false},
  "attendance_mode": "regular",
  "field_duty": null
}
```

Kontrak final backend: `api/docs/laporan-mobile-support.md` bagian 5. Pengajuan izin/cuti membawa `stage`
(`pending_supervisor` | `pending_hr` | ...) di samping `status`.

## Izin & cuti (keputusan pemilik 18 Nov 2026)

Karyawan Casual **tidak punya saldo atau hak cuti**. Mereka tetap bisa mengajukan izin dan cuti, tapi yang ditampilkan
hanya akumulasinya, karena Casual dibayar per hari kerja. Aplikasi tidak lagi menampilkan "sisa cuti" dan tidak lagi
memperingatkan "melebihi sisa cuti". Layanan mandiri tahap 2 tetap mengikuti `capabilities.can_self_service` dari server
(dibuka untuk Karyawan Casual dulu, tanpa perubahan bentuk).

`GET /mobile/leave-summary` (field `annual_quota`, `annual_used`, `annual_remaining` **dihapus**):

```json
{
  "year": 2026,
  "leave_days_used": 4,
  "permit_days_used": 2,
  "pending_days": 3,
  "by_type": [{ "name": "Cuti Tahunan", "days": 4 }, { "name": "Sakit", "days": 2 }],
  "permits_this_month": 1,
  "min_notice_days": 3
}
```

`by_type[].hours` (opsional, belum ada di kontrak) dibaca bila ada, untuk izin per jam. Tanpa itu, jenis per jam tampil
"0 hari". Mockup sudah mengirimnya.

`GET /mobile/leave-types` — hanya jenis yang aktif, urut sesuai `sort_order`:

```json
[{ "id": "uuid", "group": "permit", "name": "Sakit", "attendance_code": "S", "unit": "day",
   "attachment_rule": "required_over_days", "attachment_over_days": 1 }]
```

- `group`: `permit` (izin) | `leave` (cuti). Form Izin menampilkan grup `permit`, form Cuti grup `leave`.
- `unit`: `day` (hari kalender) | `workday` (Senin–Jumat; server tetap menghitung dari jadwal) | `hour` (satu tanggal
  dengan jam mulai–selesai).
- `attachment_rule`: `none` (kolom lampiran disembunyikan) | `optional` | `required` | `required_over_days` (wajib bila
  durasi > `attachment_over_days` hari).

`GET /mobile/approvals/{id}`: jangan kirim `leave_balance_before` / `leave_balance_after` (atau kirim `null`). Kartu
"Sisa cuti" di detail persetujuan atasan hanya muncul bila keduanya terisi.

`POST /mobile/leave-requests` sekarang mengirim `leave_type_id`. Field lama `kind` (= `group`) dan `type` (= `name`)
tetap dikirim agar kompatibel. `all_day` diturunkan dari `unit` (`'0'` bila `hour`). Server sebaiknya memakai
`leave_type_id` dan menolak 422 bila jenis tidak aktif.

## Perbedaan dari PRD yang perlu disepakati

1. **Dinas luar** dikirim lewat `POST /mobile/attendance-events` dengan
   `attendance_mode: "field_duty"` dan `field_duty: {destination, agenda, party, estimated_end, letter_number, attachment_name}`,
   bukan lewat `/mobile/field-duty-attendance`. Alasannya, antrean offline tetap satu.
   Unggah lampiran surat tugas belum ada; saat ini hanya nama file yang dikirim.
2. Endpoint **tambahan** yang ditandai di tabel di atas tidak ada di PRD 8.1.
3. Mockup **tidak menolak** absen di luar jendela shift, supaya alur bisa dicoba kapan saja. Server asli wajib menerapkan PROXY-13 dan aturan jendela absen.
