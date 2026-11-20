import 'mock_db.dart';
import 'mock_leave.dart';
import 'mock_server.dart';

/// Endpoint mockup: persetujuan atasan (tahap 2, PRD 4.15).
final approvalRoutes = [
  MockRoute('GET', '/mobile/approvals', _list),
  MockRoute('GET', '/mobile/approvals/{id}', _detail),
  MockRoute('POST', '/mobile/approvals/{id}/decision', _decide),
];

/// Pengajuan bawahan. Kunci 'request' memegang Map yang SAMA dengan
/// mockLeaveRequests (mock_leave.dart), sehingga status ikut berubah.
/// 'supervisor_ids' = atasan yang boleh memutuskan.
final _approvals = <Map<String, dynamic>>[
  {
    'id': 'A1',
    'supervisor_ids': ['102', '103'],
    'employee': _employee('Siti Rahmawati', 'Pemetik Teh', '2026010112'),
    'request': mockLeaveRequests.firstWhere((x) => x['id'] == 'L1'),
    'team_warning': '1 anggota tim juga cuti pada 12 Nov',
    // leave_balance_before/after tidak dikirim lagi: Karyawan Casual tidak
    // punya saldo cuti (keputusan pemilik 18 Nov 2026). Kartu "Sisa cuti"
    // di detail persetujuan otomatis tersembunyi bila field ini kosong.
    'team_availability': [
      {'date': '2026-11-11', 'present': 7, 'total': 8},
      {'date': '2026-11-12', 'present': 6, 'total': 8},
      {'date': '2026-11-13', 'present': 7, 'total': 8},
    ],
    'team_note':
        'Andi Saputra (Pemetik Teh) juga cuti pada Kam, 12 Nov. '
        'Pengganti sudah ditunjuk.',
  },
  {
    'id': 'A2',
    'supervisor_ids': ['102', '103'],
    'employee': _employee('Dedi Kurniawan', 'Pemetik Teh', '2026010131'),
    'request': leaveRequest(
      'L90',
      userId: '131',
      kind: 'permit',
      type: 'Datang Terlambat',
      start: '2026-11-06',
      end: '2026-11-06',
      allDay: false,
      startTime: '08:00',
      endTime: '10:00',
      hours: 2,
      status: 'pending',
      submittedAt: DateTime.now()
          .subtract(const Duration(hours: 3))
          .toIso8601String(),
      reason: 'Mengantar anak kontrol ke rumah sakit.',
    ),
  },
  {
    'id': 'A3',
    'supervisor_ids': ['102', '103'],
    'employee': _employee('Siti Nurhaliza', 'Pemetik Teh', '2026010140'),
    'request': leaveRequest(
      'L91',
      userId: '140',
      kind: 'permit',
      type: 'Sakit',
      start: '2026-11-05',
      end: '2026-11-06',
      days: 2,
      status: 'pending',
      submittedAt: DateTime.now()
          .subtract(const Duration(hours: 2))
          .toIso8601String(),
      reason: 'Demam tinggi, disarankan dokter untuk istirahat 2 hari.',
      attachment: 'surat-dokter-siti.pdf',
    ),
    'attachment_size': '240 KB',
  },
  {
    'id': 'A4',
    'supervisor_ids': ['102', '103'],
    'employee': _employee('Rina Marlina', 'Pemetik Teh', '2026010118'),
    'request': leaveRequest(
      'L92',
      userId: '118',
      kind: 'permit',
      type: 'Keperluan Keluarga',
      start: '2026-11-02',
      end: '2026-11-02',
      days: 1,
      status: 'approved',
      submittedAt: '2026-10-30T08:00:00+07:00',
      reason: 'Mengurus dokumen keluarga.',
      decidedBy: 'Dewi Lestari',
      decidedAt: '2026-10-30T10:00:00+07:00',
    ),
  },
  {
    'id': 'A5',
    'supervisor_ids': ['102', '103'],
    'employee': _employee('Andi Saputra', 'Pemetik Teh', '2026010101'),
    'request': leaveRequest(
      'L93',
      userId: '1011',
      kind: 'leave',
      type: 'Cuti Tahunan',
      start: '2026-11-03',
      end: '2026-11-04',
      days: 2,
      status: 'rejected',
      submittedAt: '2026-11-01T08:00:00+07:00',
      reason: 'Liburan keluarga.',
      decidedBy: 'Dewi Lestari',
      decidedAt: '2026-11-01T12:00:00+07:00',
      rejectReason: 'Bentrok jadwal tim',
    ),
  },
];

Map<String, dynamic> _employee(String name, String position, String nik) => {
  'name': name,
  'position_name': position,
  'nik': nik,
  'sub_unit_name': 'Kebun Kertamanah',
};

/// Dipanggil mock_leave.dart saat karyawan mengirim pengajuan baru,
/// agar pengajuan itu muncul di daftar atasannya.
void addApprovalForRequest(MockUser user, Map<String, dynamic> request) {
  final supervisor = MockDb.users
      .where((u) => u.name == user.supervisorName)
      .firstOrNull;
  _approvals.add({
    'id': 'A${request['id']}',
    'supervisor_ids': [if (supervisor != null) supervisor.id],
    'employee': _employee(user.name, user.positionName, user.nik),
    'request': request,
  });
}

List<Map<String, dynamic>> _visibleTo(MockUser u) {
  if (!u.canApprove) {
    throw MockResponse.error(403, 'Anda tidak memiliki wewenang persetujuan.');
  }
  return _approvals
      .where((a) => (a['supervisor_ids'] as List).contains(u.id))
      .where((a) => a['request']['status'] != 'cancelled')
      .toList();
}

/// GET /mobile/approvals?status=pending|approved|rejected|all
MockResponse _list(MockRequest r) {
  final all = _visibleTo(r.user);
  final status = (r.query['status'] ?? 'pending').toString();
  int count(String s, [String? kind]) => all
      .where(
        (a) =>
            a['request']['status'] == s &&
            (kind == null || a['request']['kind'] == kind),
      )
      .length;

  return MockResponse.ok({
    'summary': {
      'pending': count('pending'),
      'pending_leave': count('pending', 'leave'),
      'pending_permit': count('pending', 'permit'),
      'pending_overtime': count('pending', 'overtime'),
      'pending_field_duty': count('pending', 'field_duty'),
      'approved_this_month': 14 + count('approved'),
      'rejected_this_month': count('rejected'),
      'team_on_leave_today': 2,
    },
    'items': status == 'all'
        ? all
        : all.where((a) => a['request']['status'] == status).toList(),
  });
}

/// GET /mobile/approvals/{id}
MockResponse _detail(MockRequest r) {
  final item = _visibleTo(r.user)
      .where((a) => a['id'] == r.params['id'])
      .firstOrNull;
  if (item == null) throw MockResponse.error(404, 'Pengajuan tidak ditemukan.');
  return MockResponse.ok(item);
}

/// POST /mobile/approvals/{id}/decision
/// Body: { decision: 'approve' | 'reject', reason, note }
MockResponse _decide(MockRequest r) {
  final user = r.user;
  final item = _visibleTo(user)
      .where((a) => a['id'] == r.params['id'])
      .firstOrNull;
  if (item == null) throw MockResponse.error(404, 'Pengajuan tidak ditemukan.');

  final request = item['request'] as Map<String, dynamic>;
  if (request['status'] != 'pending') {
    throw MockResponse.error(422, 'Pengajuan sudah diputuskan.');
  }
  final decision = r.body['decision'];
  final reason = (r.body['reason'] ?? '').toString().trim();
  if (decision == 'reject' && reason.isEmpty) {
    throw MockResponse.error(422, 'Alasan penolakan wajib diisi.');
  }

  // Catat siapa, kapan, dan alasannya (APPR-06).
  request['status'] = decision == 'approve' ? 'approved' : 'rejected';
  request['stage'] = request['status'];
  request['decided_by'] = user.name;
  request['decided_at'] = DateTime.now().toIso8601String();
  request['reject_reason'] = decision == 'reject' ? reason : null;
  request['decision_note'] = r.body['note'];
  return MockResponse.ok(item);
}
