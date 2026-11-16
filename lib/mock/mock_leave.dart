import '../core/formatters.dart';
import 'mock_approval.dart';
import 'mock_db.dart';
import 'mock_server.dart';

/// Endpoint mockup: izin dan cuti (tahap 2, PRD 4.13).
final leaveRoutes = [
  MockRoute('GET', '/mobile/leave-summary', _summary),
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

/// GET /mobile/leave-summary
MockResponse _summary(MockRequest r) {
  final mine = _mine(r.user);
  final now = DateTime.now();
  int sumDays(String status) => mine
      .where(
        (x) =>
            x['kind'] == 'leave' &&
            x['type'] == 'Cuti Tahunan' &&
            x['status'] == status,
      )
      .fold(0, (a, x) => a + (x['duration_days'] as int));
  final used = sumDays('approved');
  return MockResponse.ok({
    'year': now.year,
    'annual_quota': 12,
    'annual_used': used + 3, // + cuti yang sudah lewat (contoh)
    'annual_remaining': 12 - used - 3,
    'pending_days': sumDays('pending'),
    'permits_this_month': mine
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
/// Field: kind, type, start_date, end_date, all_day ('1'/'0'), start_time,
/// end_time, reason, substitute_id, phone, attachment (file).
MockResponse _create(MockRequest r) {
  final user = r.user;
  final b = r.body;
  final start = DateTime.parse(b['start_date']);
  final end = DateTime.parse(b['end_date'] ?? b['start_date']);
  final allDay = b['all_day'] != '0';

  if ((b['reason'] ?? '').toString().trim().isEmpty) {
    throw MockResponse.error(422, 'Alasan wajib diisi.');
  }
  var days = 0;
  for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
    if (d.weekday <= DateTime.friday) days++;
  }
  if (b['type'] == 'Sakit' && days > 1 && b['attachment'] == null) {
    throw MockResponse.error(
      422,
      'Izin sakit lebih dari 1 hari wajib melampirkan surat dokter.',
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
    kind: b['kind'] ?? 'permit',
    type: b['type'] ?? 'Lainnya',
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
    attachment: b['attachment'],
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
