import '../core/formatters.dart';
import 'mock_approval.dart';
import 'mock_db.dart';
import 'mock_server.dart';

/// Endpoint mockup: izin dan cuti (tahap 2, PRD 4.13).
final leaveRoutes = [
  MockRoute('GET', '/mobile/leave-summary', _summary),
  MockRoute('GET', '/mobile/leave-types', _types),
  MockRoute('GET', '/mobile/leave-requests', _list),
  MockRoute('POST', '/mobile/leave-requests', _create),
  MockRoute('POST', '/mobile/leave-requests/{id}/cancel', _cancel),
  MockRoute('GET', '/mobile/leave-substitutes', _substitutes),
];

/// Semua pengajuan izin/cuti. Map yang sama juga dipakai di
/// mock_approval.dart, jadi keputusan atasan langsung terlihat di sini.
final mockLeaveRequests = <Map<String, dynamic>>[
  leaveRequest(
    'L1',
    userId: '101',
    kind: 'leave',
    type: 'Cuti Tahunan',
    start: '2026-11-11',
    end: '2026-11-13',
    days: 3,
    status: 'pending',
    submittedAt: '2026-11-04T14:20:00+07:00',
    reason: 'Menghadiri acara pernikahan saudara di Yogyakarta.',
    substitute: 'Rina Marlina',
    phone: '0812-2045-4387',
  ),
  leaveRequest(
    'L2',
    userId: '101',
    kind: 'permit',
    type: 'Sakit',
    start: '2026-10-27',
    end: '2026-10-27',
    days: 1,
    status: 'approved',
    submittedAt: '2026-10-26T19:00:00+07:00',
    reason: 'Demam.',
    decidedBy: 'Dewi Lestari',
    decidedAt: '2026-10-26T20:00:00+07:00',
  ),
  leaveRequest(
    'L3',
    userId: '101',
    kind: 'permit',
    type: 'Datang Terlambat',
    start: '2026-10-15',
    end: '2026-10-15',
    allDay: false,
    startTime: '08:00',
    endTime: '10:00',
    hours: 2,
    status: 'approved',
    submittedAt: '2026-10-14T16:00:00+07:00',
    reason: 'Mengantar anak ke sekolah.',
    decidedBy: 'Dewi Lestari',
    decidedAt: '2026-10-14T17:00:00+07:00',
  ),
  leaveRequest(
    'L4',
    userId: '101',
    kind: 'leave',
    type: 'Cuti Tahunan',
    start: '2026-09-02',
    end: '2026-09-03',
    days: 2,
    status: 'rejected',
    submittedAt: '2026-08-28T09:00:00+07:00',
    reason: 'Acara keluarga.',
    decidedBy: 'Dewi Lestari',
    decidedAt: '2026-08-29T09:00:00+07:00',
    rejectReason: 'bertepatan dengan audit internal',
  ),
];

/// Membuat satu pengajuan dalam bentuk JSON API.
Map<String, dynamic> leaveRequest(
  String id, {
  required String userId,
  required String kind,
  required String type,
  required String start,
  required String end,
  required String status,
  required String submittedAt,
  required String reason,
  bool allDay = true,
  int days = 0,
  int hours = 0,
  String? startTime,
  String? endTime,
  String? substitute,
  String? phone,
  String? attachment,
  String? decidedBy,
  String? decidedAt,
  String? rejectReason,
}) => {
  'id': id,
  'user_id': userId,
  'kind': kind,
  'type': type,
  'start_date': start,
  'end_date': end,
  'all_day': allDay,
  'start_time': startTime,
  'end_time': endTime,
  'duration_days': days,
  'duration_hours': hours,
  'reason': reason,
  'status': status,
  // Status rinci (server asli: pending_supervisor | pending_hr | ...).
  // Mockup tidak meniru tahap Admin SDM: keputusan atasan langsung final.
  'stage': status == 'pending' ? 'pending_supervisor' : status,
  'submitted_at': submittedAt,
  'substitute_name': substitute,
  'phone': phone,
  'attachment_name': attachment,
  'decided_by': decidedBy,
  'decided_at': decidedAt,
  'reject_reason': rejectReason,
};

List<Map<String, dynamic>> _mine(MockUser u) =>
    mockLeaveRequests.where((r) => r['user_id'] == u.id).toList()..sort(
      (a, b) =>
          (b['start_date'] as String).compareTo(a['start_date'] as String),
    );

/// Jenis izin & cuti (meniru seed backend, Bagian F1). Diatur Admin SDM di
/// web; hanya yang aktif dikirim ke HP. TIDAK ada saldo / "potong saldo".
final mockLeaveTypes = <Map<String, dynamic>>[
  _type('lt-1', 'leave', 'Cuti Tahunan', 'C', 'workday', 'optional'),
  _type('lt-2', 'permit', 'Sakit', 'S', 'day', 'required_over_days', over: 1),
  _type('lt-3', 'permit', 'Keperluan Keluarga', 'I', 'day', 'optional'),
  _type('lt-4', 'permit', 'Datang Terlambat', 'K', 'hour', 'optional'),
  _type('lt-5', 'permit', 'Pulang Cepat', 'K', 'hour', 'optional'),
  _type('lt-6', 'permit', 'Keluar Kantor', 'K', 'hour', 'optional'),
  _type('lt-7', 'leave', 'Cuti Melahirkan', 'C', 'day', 'required', active: false),
];

Map<String, dynamic> _type(
  String id,
  String group,
  String name,
  String code,
  String unit,
  String attachmentRule, {
  int? over,
  bool active = true,
}) => {
  'id': id,
  'group': group,
  'name': name,
  'attendance_code': code,
  'unit': unit,
  'attachment_rule': attachmentRule,
  'attachment_over_days': over,
  'is_active': active, // tidak dikirim ke HP
};

/// GET /mobile/leave-types — hanya yang aktif.
MockResponse _types(MockRequest r) {
  r.user;
  return MockResponse.ok([
    for (final t in mockLeaveTypes)
      if (t['is_active'] == true) Map.of(t)..remove('is_active'),
  ]);
}

/// GET /mobile/leave-summary — akumulasi tahun ini, BUKAN saldo
/// (Karyawan Casual tidak punya hak cuti; keputusan pemilik 18 Nov 2026).
MockResponse _summary(MockRequest r) {
  final now = DateTime.now();
  final thisYear = _mine(r.user)
      .where((x) => (x['start_date'] as String).startsWith('${now.year}'))
      .toList();
  final approved = thisYear.where((x) => x['status'] == 'approved').toList();
  int days(Iterable<Map<String, dynamic>> xs) =>
      xs.fold(0, (a, x) => a + (x['duration_days'] as int));

  // Akumulasi per jenis, urut sesuai daftar jenis.
  final byType = <String, ({int days, int hours})>{};
  for (final x in approved) {
    final old = byType[x['type']] ?? (days: 0, hours: 0);
    byType[x['type']] = (
      days: old.days + (x['duration_days'] as int),
      hours: old.hours + (x['duration_hours'] as int),
    );
  }

  return MockResponse.ok({
    'year': now.year,
    'leave_days_used': days(approved.where((x) => x['kind'] == 'leave')),
    'permit_days_used': days(approved.where((x) => x['kind'] == 'permit')),
    'pending_days': days(thisYear.where((x) => x['status'] == 'pending')),
    'by_type': [
      for (final e in byType.entries)
        // 'hours' tambahan mockup (belum di kontrak) untuk izin per jam.
        {'name': e.key, 'days': e.value.days, 'hours': e.value.hours},
    ],
    'permits_this_month': thisYear
        .where(
          (x) =>
              x['kind'] == 'permit' &&
              (x['start_date'] as String).startsWith(Fmt.apiMonth(now)),
        )
        .length,
    'min_notice_days': 3,
  });
}

/// GET /mobile/leave-requests
MockResponse _list(MockRequest r) => MockResponse.ok(_mine(r.user));

/// POST /mobile/leave-requests (multipart)
/// Field: leave_type_id, kind, type (nama), start_date, end_date,
/// all_day ('1'/'0'), start_time, end_time, reason, substitute_id, phone,
/// attachment (file). Jenis dicari dari leave_type_id (cadangan: nama).
MockResponse _create(MockRequest r) {
  final user = r.user;
  final b = r.body;
  final start = DateTime.parse(b['start_date']);
  final end = DateTime.parse(b['end_date'] ?? b['start_date']);

  final type = mockLeaveTypes
      .where(
        (t) =>
            t['is_active'] == true &&
            (t['id'] == b['leave_type_id'] || t['name'] == b['type']),
      )
      .firstOrNull;
  if (type == null) {
    throw MockResponse.error(422, 'Jenis izin/cuti tidak aktif.');
  }
  final allDay = type['unit'] != 'hour';

  if ((b['reason'] ?? '').toString().trim().isEmpty) {
    throw MockResponse.error(422, 'Alasan wajib diisi.');
  }
  var days = 0;
  for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
    if (type['unit'] != 'workday' || d.weekday <= DateTime.friday) days++;
  }
  final needsAttachment = switch (type['attachment_rule']) {
    'required' => true,
    'required_over_days' => days > (type['attachment_over_days'] ?? 0),
    _ => false,
  };
  if (needsAttachment && b['attachment'] == null) {
    throw MockResponse.error(
      422,
      '${type['name']} wajib melampirkan dokumen pendukung.',
    );
  }

  var hours = 0;
  if (!allDay && b['start_time'] != null && b['end_time'] != null) {
    int toMin(String t) =>
        int.parse(t.split(':')[0]) * 60 + int.parse(t.split(':')[1]);
    hours = ((toMin(b['end_time']) - toMin(b['start_time'])) / 60).ceil();
  }

  final substitute = _substituteList
      .where((s) => s['id'] == b['substitute_id'])
      .map((s) => s['name'])
      .firstOrNull;

  final request = leaveRequest(
    'L${DateTime.now().millisecondsSinceEpoch}',
    userId: user.id,
    kind: type['group'],
    type: type['name'],
    start: b['start_date'],
    end: b['end_date'] ?? b['start_date'],
    allDay: allDay,
    startTime: b['start_time'],
    endTime: b['end_time'],
    days: allDay ? days : 0,
    hours: hours,
    status: 'pending',
    submittedAt: DateTime.now().toIso8601String(),
    reason: b['reason'],
    substitute: substitute?.toString(),
    phone: b['phone'],
    attachment: type['attachment_rule'] == 'none' ? null : b['attachment'],
  );
  mockLeaveRequests.add(request);
  addApprovalForRequest(user, request); // muncul di Persetujuan Tim atasan
  return MockResponse.ok(request);
}

/// POST /mobile/leave-requests/{id}/cancel
MockResponse _cancel(MockRequest r) {
  final user = r.user;
  final request = mockLeaveRequests
      .where((x) => x['id'] == r.params['id'] && x['user_id'] == user.id)
      .firstOrNull;
  if (request == null) {
    throw MockResponse.error(404, 'Pengajuan tidak ditemukan.');
  }
  if (request['status'] != 'pending') {
    throw MockResponse.error(
      422,
      'Pengajuan sudah diproses. Perubahan hanya lewat Admin SDM.',
    );
  }
  request['status'] = 'cancelled';
  request['stage'] = 'cancelled';
  return MockResponse.ok(request);
}

final _substituteList = [
  {
    'id': 's1',
    'name': 'Rina Marlina',
    'position': 'Pemetik Teh · Kebun Kertamanah',
  },
  {
    'id': 's2',
    'name': 'Andi Saputra',
    'position': 'Pemetik Teh · Kebun Kertamanah',
  },
  {
    'id': 's3',
    'name': 'Dedi Kurnia',
    'position': 'Pemetik Teh · Kebun Kertamanah',
  },
];

/// GET /mobile/leave-substitutes — rekan satu kelompok kerja.
MockResponse _substitutes(MockRequest r) {
  r.user;
  return MockResponse.ok(_substituteList);
}
