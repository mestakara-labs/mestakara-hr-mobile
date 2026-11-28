import '../core/formatters.dart';
import 'mock_approval.dart';
import 'mock_db.dart';
import 'mock_server.dart';

/// Endpoint mockup: lembur (desain 28 Nov 2026, kontrak api-0c).
///
/// Mandor / BRM-5 ke atas mengajukan lembur untuk diri + bawahan; satu
/// dokumen per karyawan, dikelompokkan per kiriman (batch_id). Mockup tidak
/// meniru tahap Superadmin: keputusan atasan pengaju langsung final.
final overtimeRoutes = <MockRoute>[
  MockRoute('GET', '/mobile/overtimes', _list),
  MockRoute('GET', '/mobile/overtimes/subordinate-proposals', _proposals),
  MockRoute('GET', '/mobile/overtimes/candidates', _candidates),
  MockRoute('GET', '/mobile/overtimes/batches/{id}', _batch),
  MockRoute('POST', '/mobile/overtimes', _create),
];

/// Data orang (meniru Master Organisasi). Dipakai juga mock_organization.
/// 'supervisor' = id atasan langsung.
final mockPeople = <String, Map<String, dynamic>>{
  'e100': _p('Agus Permadi', 'Asisten Kebun', 'Tetap', 3, null, '-'),
  '103': _p('Budi Santoso', 'Mandor Kebun', 'Tetap', 4, 'e100', '-'),
  '102': _p('Dewi Lestari', 'Mandor Regu Petik', 'Casual', 5, '103', 'Regu Petik A'),
  '101': _p('Siti Rahmawati', 'Pemetik Teh', 'Casual', 7, '102', 'Regu Petik A'),
  'e201': _p('Rina Marlina', 'Pemetik Teh', 'PKWT', 7, '102', 'Regu Petik A'),
  'e202': _p('Dedi Kurniawan', 'Pemetik Teh', 'Tetap', 7, '102', 'Regu Petik A'),
  'e203': _p('Siti Nurhaliza', 'Pemetik Teh', 'Casual', 7, '102', 'Regu Petik A'),
  'e301': _p('Agus Wijaya', 'Mandor Regu Petik', 'Casual', 5, '103', 'Regu Petik B'),
  'e302': _p('Lina Nurhayati', 'Pemetik Teh', 'Casual', 7, 'e301', 'Regu Petik B'),
};

Map<String, dynamic> _p(
  String name,
  String title,
  String status,
  int brm,
  String? supervisor,
  String group,
) => {
  'name': name,
  'position_title': title,
  'employment_status': status,
  'brm_level': brm,
  'supervisor': supervisor,
  'work_group_name': group,
};

String mockInitials(String name) => name
    .split(' ')
    .where((w) => w.isNotEmpty)
    .take(2)
    .map((w) => w[0].toUpperCase())
    .join();

/// Bawahan langsung [id].
List<String> mockDirectSubordinates(String id) => [
  for (final e in mockPeople.entries)
    if (e.value['supervisor'] == id) e.key,
];

/// Semua bawahan [id] (seluruh tingkat).
List<String> _descendants(String id) => [
  for (final s in mockDirectSubordinates(id)) ...[s, ..._descendants(s)],
];

/// Upah lembur per jam (contoh).
const _ratePerHour = 27000;
const _rulesNote =
    'Kelipatan 30 menit · keterangan wajib diisi · Lembur DW mulai 17.00';

/// Satu dokumen lembur per karyawan. Bentuknya sama dengan 'request' di
/// mock_approval.dart (Map yang sama dipakai di sana), jadi keputusan atasan
/// langsung terlihat di sini.
final _rows = <Map<String, dynamic>>[];
var _seeded = false;
var _seq = 0;

int _toMin(String t) =>
    int.parse(t.split(':')[0]) * 60 + int.parse(t.split(':')[1]);

Map<String, dynamic> _row({
  required String batchId,
  required String submitterId,
  required String employeeId,
  required DateTime date,
  required String start,
  required String end,
  required String description,
  String status = 'pending',
  String? rejectReason,
  String? note,
  int batchSize = 1,
}) {
  _seq++;
  final submitter = mockPeople[submitterId]!;
  final hours = (_toMin(end) - _toMin(start)) / 60;
  final supervisor = submitter['supervisor'];
  return {
    'id': 'OT$_seq',
    'number': 'LBR/${date.year}/${_seq.toString().padLeft(4, '0')}',
    'user_id': employeeId,
    'employee_id': employeeId,
    'submitter_id': submitterId,
    'batch_id': batchId,
    'kind': 'overtime',
    'type': 'Lembur',
    'start_date': Fmt.apiDate(date),
    'end_date': Fmt.apiDate(date),
    'all_day': false,
    'start_time': start,
    'end_time': end,
    'duration_days': 0,
    'duration_hours': hours,
    'reason': description,
    'status': status,
    'stage': status == 'pending'
        ? (supervisor == null ? 'pending_hr' : 'pending_supervisor')
        : status,
    'submitted_at': date
        .add(const Duration(hours: 20))
        .toIso8601String(),
    'reject_reason': rejectReason,
    'note_for_employee': note,
    'overtime': {
      'batch_id': batchId,
      'batch_size': batchSize,
      'submitted_by': {'employee_id': submitterId, 'name': submitter['name']},
      'type': 'Reguler',
      'approved_start_time': null,
      'approved_end_time': null,
      'approved_minutes': null,
      'approved_description': null,
      'is_adjusted': false,
      'adjustment_reason': null,
    },
  };
}

/// Buat satu kiriman; dokumen yang menunggu didaftarkan ke persetujuan
/// atasan langsung pengaju.
void _addBatch({
  required String submitterId,
  required List<String> employeeIds,
  required DateTime date,
  required String start,
  required String end,
  required String description,
  Map<String, String> statuses = const {},
  Map<String, String> rejectReasons = const {},
}) {
  final batchId = 'B${_seq + 1}';
  final supervisor = mockPeople[submitterId]!['supervisor'] as String?;
  for (final id in employeeIds) {
    final row = _row(
      batchId: batchId,
      submitterId: submitterId,
      employeeId: id,
      date: date,
      start: start,
      end: end,
      description: description,
      status: statuses[id] ?? 'pending',
      rejectReason: rejectReasons[id],
      batchSize: employeeIds.length,
    );
    _rows.add(row);
    final person = mockPeople[id]!;
    addOvertimeApproval(
      supervisorId: supervisor,
      employeeName: person['name'],
      positionName: person['position_title'],
      request: row,
    );
  }
}

/// Data contoh (relatif terhadap hari ini, agar selalu di masa lalu).
void seedMockOvertime() {
  if (_seeded) return;
  _seeded = true;
  final today = DateTime.now();
  DateTime ago(int days) =>
      DateTime(today.year, today.month, today.day - days);

  _addBatch(
    submitterId: '102',
    employeeIds: ['102', 'e201', '101', 'e203'],
    date: ago(1),
    start: '16:00',
    end: '19:00',
    description: 'Pengawasan petik blok 12 hingga selesai',
  );
  _addBatch(
    submitterId: '102',
    employeeIds: ['102'],
    date: ago(8),
    start: '16:00',
    end: '18:00',
    description: 'Rekap timbang pucuk regu akhir minggu',
    statuses: {'102': 'approved'},
  );
  _addBatch(
    submitterId: '102',
    employeeIds: ['102', 'e201'],
    date: ago(15),
    start: '16:00',
    end: '17:00',
    description: 'Pendampingan angkut pucuk ke pabrik',
    statuses: {'102': 'approved', 'e201': 'rejected'},
    rejectReasons: {'e201': 'Tidak tercatat absen pulang hari itu.'},
  );
  _addBatch(
    submitterId: 'e301',
    employeeIds: ['e301', 'e302'],
    date: ago(2),
    start: '16:00',
    end: '18:00',
    description: 'Petik susulan blok 7 sebelum hujan',
  );
  // Disesuaikan Superadmin: diajukan 2 jam, disetujui 1 jam.
  final adjusted = _rows.firstWhere((r) => r['employee_id'] == '102' && r['status'] == 'approved');
  adjusted['overtime'] = {
    ...adjusted['overtime'] as Map<String, dynamic>,
    'approved_start_time': '16:00',
    'approved_end_time': '17:00',
    'approved_minutes': 60,
    'approved_description': 'Rekap timbang pucuk regu (dihentikan pukul 17.00).',
    'is_adjusted': true,
    'adjustment_reason': 'Absen pulang 17.05, jam selesai disesuaikan.',
  };
  adjusted['note_for_employee'] = 'Lembur dihitung sampai jam absen pulang.';
}

// ---------------------------------------------------------------------------
// Bentuk JSON (OvertimeBatchPresenter)
// ---------------------------------------------------------------------------

Map<String, dynamic> _rowJson(Map<String, dynamic> r, String viewerId) {
  final p = mockPeople[r['employee_id']]!;
  final ot = r['overtime'] as Map<String, dynamic>;
  final approved = r['status'] == 'approved';
  final minutes = approved
      ? (ot['approved_minutes'] ?? ((r['duration_hours'] as num) * 60).round())
      : null;
  return {
    'request_id': r['id'],
    'number': r['number'],
    'employee_id': r['employee_id'],
    'name': p['name'],
    'initials': mockInitials(p['name']),
    'position_title': p['position_title'],
    'is_self': r['employee_id'] == viewerId,
    'status': r['status'],
    'stage': r['stage'],
    'start_time': r['start_time'],
    'end_time': r['end_time'],
    'hours': r['duration_hours'],
    'approved_start_time': approved ? (ot['approved_start_time'] ?? r['start_time']) : null,
    'approved_end_time': approved ? (ot['approved_end_time'] ?? r['end_time']) : null,
    'approved_minutes': minutes,
    'approved_hours': minutes == null ? null : minutes / 60,
    'approved_description': approved ? (ot['approved_description'] ?? r['reason']) : null,
    'is_adjusted': ot['is_adjusted'] == true,
    'adjustment_reason': ot['adjustment_reason'],
    'reject_reason': r['status'] == 'rejected' ? r['reject_reason'] : null,
    'note_for_employee': r['note_for_employee'] ?? r['decision_note'],
    'decided_at': r['decided_at'],
  };
}

Map<String, dynamic> _batchJson(List<Map<String, dynamic>> rows, String viewerId) {
  final submitterId = rows.first['submitter_id'] as String;
  rows = [...rows]..sort((a, b) {
    String key(Map<String, dynamic> r) =>
        '${r['employee_id'] == submitterId ? 0 : 1}${mockPeople[r['employee_id']]!['name']}';
    return key(a).compareTo(key(b));
  });
  final first = rows.first;
  final statuses = rows.map((r) => r['status']).toSet();
  final pending = rows.where((r) => r['status'] == 'pending').toList();
  final includesSelf = rows.any((r) => r['employee_id'] == viewerId);
  final others = rows.length - (includesSelf ? 1 : 0);
  final submitter = mockPeople[submitterId]!;
  final firstName = mockPeople[first['employee_id']]!['name'];
  final decided = rows.where((r) => r['decided_by'] != null).firstOrNull;
  return {
    'batch_id': first['batch_id'],
    'date': first['start_date'],
    'start_time': first['start_time'],
    'end_time': first['end_time'],
    'hours': first['duration_hours'],
    'description': first['reason'],
    'type': 'Reguler',
    'source': 'mobile',
    'status': pending.isNotEmpty
        ? 'pending'
        : statuses.length == 1
        ? statuses.first
        : 'partial',
    'stage': pending.isEmpty
        ? null
        : pending.any((r) => r['stage'] == 'pending_supervisor')
        ? 'pending_supervisor'
        : 'pending_hr',
    'submitted_at': first['submitted_at'],
    'submitted_by': {
      'employee_id': submitterId,
      'name': submitter['name'],
      'position_title': submitter['position_title'],
    },
    'is_mine': submitterId == viewerId,
    'includes_self': includesSelf,
    'employee_count': rows.length,
    'for_label': includesSelf
        ? (others == 0
              ? 'Saya'
              : others == 1
              ? 'Saya + ${mockPeople[rows.firstWhere((r) => r['employee_id'] != viewerId)['employee_id']]!['name']}'
              : 'Saya + $others anggota')
        : (rows.length == 1 ? firstName : '$firstName + ${rows.length - 1} anggota'),
    'supervisor': decided == null
        ? null
        : {
            'name': decided['decided_by'],
            'decision': decided['status'] == 'rejected' ? 'reject' : 'approve',
            'decided_at': decided['decided_at'],
          },
    'employees': [for (final r in rows) _rowJson(r, viewerId)],
  };
}

Map<String, List<Map<String, dynamic>>> _byBatch(Iterable<Map<String, dynamic>> rows) {
  final map = <String, List<Map<String, dynamic>>>{};
  for (final r in rows) {
    if (r['status'] == 'cancelled') continue;
    map.putIfAbsent(r['batch_id'] as String, () => []).add(r);
  }
  return map;
}

List<Map<String, dynamic>> _sorted(List<Map<String, dynamic>> items) =>
    items..sort((a, b) => '${b['date']} ${b['submitted_at']}'.compareTo('${a['date']} ${a['submitted_at']}'));

DateTime _month(MockRequest r) {
  final now = DateTime.now();
  return DateTime.tryParse('${r.query['month']}-01') ?? DateTime(now.year, now.month, 1);
}

// ---------------------------------------------------------------------------
// Handler
// ---------------------------------------------------------------------------

/// GET /mobile/overtimes?month=2026-10 — lembur saya.
MockResponse _list(MockRequest r) {
  seedMockOvertime();
  final me = r.user.id;
  final key = Fmt.apiMonth(_month(r));
  final inMonth = _rows.where((x) => (x['start_date'] as String).startsWith(key));

  final items = <Map<String, dynamic>>[];
  for (final rows in _byBatch(inMonth).values) {
    if (rows.first['submitter_id'] == me) {
      items.add(_batchJson(rows, me)); // kiriman saya: utuh
    } else {
      final mine = rows.where((x) => x['employee_id'] == me).toList();
      if (mine.isNotEmpty) items.add(_batchJson(mine, me)); // hanya baris saya
    }
  }
  _sorted(items);

  final myRows = inMonth.where((x) => x['employee_id'] == me && x['status'] != 'cancelled');
  num minutesOf(Map<String, dynamic> x) {
    final ot = x['overtime'] as Map<String, dynamic>;
    return ot['approved_minutes'] ?? ((x['duration_hours'] as num) * 60);
  }

  final approvedMin = myRows.where((x) => x['status'] == 'approved').fold<num>(0, (a, x) => a + minutesOf(x));
  final pendingMin = myRows.where((x) => x['status'] == 'pending').fold<num>(0, (a, x) => a + minutesOf(x));

  return MockResponse.ok({
    'month': key,
    'summary': {
      'total_hours': (approvedMin + pendingMin) / 60,
      'count': myRows.where((x) => x['status'] != 'rejected').length,
      'approved_hours': approvedMin / 60,
      'pending_hours': pendingMin / 60,
      'week_hours': 0,
      'type_label': 'Lembur reguler',
      'max_hours_per_day': 4,
      'max_hours_per_week': 18,
      'estimated_pay': (approvedMin / 60 * _ratePerHour).round(),
      'estimated_pay_with_pending': ((approvedMin + pendingMin) / 60 * _ratePerHour).round(),
    },
    'rules_note': _rulesNote,
    'items': items,
  });
}

/// GET /mobile/overtimes/subordinate-proposals?month= — kiriman dari
/// bawahan LANGSUNG (baca saja).
MockResponse _proposals(MockRequest r) {
  seedMockOvertime();
  final me = r.user.id;
  final direct = mockDirectSubordinates(me).toSet();
  final key = Fmt.apiMonth(_month(r));
  final items = _sorted([
    for (final rows in _byBatch(_rows.where((x) => (x['start_date'] as String).startsWith(key))).values)
      if (direct.contains(rows.first['submitter_id'])) _batchJson(rows, me),
  ]);
  int count(String s) => items.where((i) => i['status'] == s).length;
  return MockResponse.ok({
    'month': key,
    'summary': {
      'total_hours': items.fold<num>(0, (a, i) => a + (i['hours'] as num) * (i['employee_count'] as int)),
      'proposal_count': items.length,
      'people_count': items.fold<int>(0, (a, i) => a + (i['employee_count'] as int)),
      'submitter_count': items.map((i) => i['submitted_by']['employee_id']).toSet().length,
      'pending': count('pending'),
      'approved': count('approved'),
      'rejected': count('rejected'),
      'partial': count('partial'),
    },
    'items': items,
  });
}

void _ensureCanSubmit(MockUser u) {
  if (!u.canSubmitOvertime) {
    throw MockResponse.error(403, 'Pengajuan lembur khusus jabatan Mandor / BRM-5 ke atas.', code: 'not_allowed');
  }
}

/// Bentrok per karyawan untuk jam itu (hanya already_submitted di mockup).
Map<String, Map<String, dynamic>> _conflicts(List<String> ids, String date, String start, String end) {
  final result = <String, Map<String, dynamic>>{};
  for (final id in ids) {
    for (final x in _rows) {
      if (x['employee_id'] != id || x['start_date'] != date) continue;
      if (x['status'] != 'pending' && x['status'] != 'approved') continue;
      final overlaps = _toMin(start) < _toMin(x['end_time']) && _toMin(x['start_time']) < _toMin(end);
      if (!overlaps) continue;
      final name = mockPeople[id]!['name'];
      final by = mockPeople[x['submitter_id']]!;
      result[id] = {
        'employee_id': id,
        'employee_name': name,
        'reason': 'already_submitted',
        'message': 'Lembur $name pada tanggal dan jam yang sama telah diajukan oleh ${by['name']} (${by['position_title']}).',
        'request_id': x['id'],
        'batch_id': x['batch_id'],
        'date': date,
        'start_time': x['start_time'],
        'end_time': x['end_time'],
        'submitted_by': {'employee_id': x['submitter_id'], 'name': by['name'], 'position_title': by['position_title']},
        'status': x['status'],
        'stage': x['stage'],
      };
      break;
    }
  }
  return result;
}

/// GET /mobile/overtimes/candidates?date=&start_time=&end_time=
MockResponse _candidates(MockRequest r) {
  seedMockOvertime();
  final u = r.user;
  _ensureCanSubmit(u);
  final date = (r.query['date'] ?? Fmt.apiDate(DateTime.now())).toString();
  final start = r.query['start_time']?.toString();
  final end = r.query['end_time']?.toString();
  final me = mockPeople[u.id]!;
  final ids = [u.id, ...(_descendants(u.id)..sort((a, b) => (mockPeople[a]!['name'] as String).compareTo(mockPeople[b]!['name'])))];
  final conflicts = start != null && end != null ? _conflicts(ids, date, start, end) : const {};
  final supId = me['supervisor'] as String?;
  final sup = supId == null ? null : mockPeople[supId];

  return MockResponse.ok({
    'date': date,
    'approval_flow': [
      if (sup != null)
        {'step': 1, 'role': 'supervisor', 'label': 'Atasan', 'employee_id': supId, 'name': sup['name'], 'position_title': sup['position_title']},
      {'step': sup == null ? 1 : 2, 'role': 'superadmin', 'label': 'Persetujuan akhir', 'employee_id': null, 'name': 'Superadmin SDM', 'position_title': null},
    ],
    'items': [
      for (final id in ids)
        {
          'employee_id': id,
          'name': mockPeople[id]!['name'],
          'initials': mockInitials(mockPeople[id]!['name']),
          'position_title': mockPeople[id]!['position_title'],
          'brm_level': mockPeople[id]!['brm_level'],
          'work_group_name': mockPeople[id]!['work_group_name'],
          'employment_status': mockPeople[id]!['employment_status'],
          'is_self': id == u.id,
          'conflict': conflicts[id],
        },
    ],
  });
}

/// GET /mobile/overtimes/batches/{id}
MockResponse _batch(MockRequest r) {
  seedMockOvertime();
  final me = r.user.id;
  final rows = _rows.where((x) => x['batch_id'] == r.params['id'] && x['status'] != 'cancelled').toList();
  if (rows.isEmpty) throw MockResponse.error(404, 'Pengajuan lembur tidak ditemukan.');
  final submitterId = rows.first['submitter_id'];
  final seesAll = submitterId == me || mockPeople[submitterId]!['supervisor'] == me;
  final visible = seesAll
      ? rows
      : rows.where((x) => x['employee_id'] == me || mockPeople[x['employee_id']]!['supervisor'] == me).toList();
  if (visible.isEmpty) throw MockResponse.error(404, 'Pengajuan lembur tidak ditemukan.');
  return MockResponse.ok(_batchJson(visible, me));
}

/// POST /mobile/overtimes
/// Body: { employee_ids: [..], date, start_time, end_time, description }
MockResponse _create(MockRequest r) {
  seedMockOvertime();
  final u = r.user;
  _ensureCanSubmit(u);
  final b = r.body;
  final description = (b['description'] ?? '').toString().trim();
  if (description.isEmpty) {
    throw MockResponse.error(422, 'Keterangan lembur wajib diisi.', code: 'validation_failed');
  }
  final start = b['start_time'].toString();
  final end = b['end_time'].toString();
  final minutes = _toMin(end) - _toMin(start);
  if (minutes <= 0) {
    throw MockResponse.error(422, 'Jam selesai harus setelah jam mulai.', code: 'validation_failed');
  }
  if (minutes % 30 != 0) {
    throw MockResponse.error(422, 'Lembur dicatat dalam kelipatan 30 menit.', code: 'validation_failed');
  }
  if (minutes > 4 * 60) {
    throw MockResponse.error(422, 'Lembur maksimal 4 jam per hari.', code: 'validation_failed');
  }
  final requested = [for (final id in (b['employee_ids'] as List? ?? const [])) id.toString()];
  final ids = requested.isEmpty ? [u.id] : requested;
  final allowed = {u.id, ..._descendants(u.id)};
  final outside = ids.where((id) => !allowed.contains(id)).toList();
  if (outside.isNotEmpty) {
    throw MockResponse.error(422, 'Lembur hanya bisa diajukan untuk Anda sendiri dan bawahan Anda.', code: 'not_allowed', data: {'employee_ids': outside});
  }
  final date = b['date'].toString();
  final conflicts = _conflicts(ids, date, start, end);
  if (conflicts.isNotEmpty) {
    throw MockResponse.error(422, conflicts.values.first['message'], code: 'overtime_conflict', data: {'conflicts': conflicts.values.toList()});
  }

  final before = _rows.length;
  _addBatch(
    submitterId: u.id,
    employeeIds: ids,
    date: DateTime.parse(date),
    start: start,
    end: end,
    description: description,
  );
  final created = _rows.sublist(before);
  return MockResponse(201, {'data': _batchJson(created, u.id)});
}
