import '../core/formatters.dart';
import 'mock_db.dart';
import 'mock_server.dart';

/// Endpoint mockup: panel Admin Sub Unit & Superadmin (/mobile/admin/*).
///
/// Endpoint khusus aplikasi menjawab { data }; endpoint web yang dipakai
/// ulang menjawab { success, message, data } (lihat [_web]). Hak akses
/// mengikuti admin.abilities akun contoh (Sri Wahyuni = Admin Sub Unit,
/// Hendra Gunawan = Superadmin). Unduhan mengembalikan JSON contoh, bukan
/// file xlsx/pdf asli.
final adminRoutes = <MockRoute>[
  MockRoute('GET', '/mobile/admin/overview', _overview),
  MockRoute('GET', '/mobile/admin/clock-candidates', _clockCandidates),
  MockRoute('POST', '/mobile/admin/clock', _clock),
  MockRoute('GET', '/mobile/admin/attendance-records', _records),
  MockRoute('GET', '/mobile/admin/attendance-records/summary', _recap),
  MockRoute('GET', '/mobile/admin/attendance-records/export', _export),
  MockRoute('GET', '/mobile/admin/employees/{id}/attendance-records', _employeeRecords),
  MockRoute('GET', '/mobile/admin/leave-requests', _leaves),
  MockRoute('POST', '/mobile/admin/leave-requests/verify-bulk', _verifyLeaves),
  MockRoute('POST', '/mobile/admin/leave-requests/reject-bulk', _rejectLeaves),
  MockRoute('GET', '/mobile/admin/overtime-requests', _overtimes),
  MockRoute('POST', '/mobile/admin/overtime-requests/approve-bulk', _approveOvertimes),
  MockRoute('POST', '/mobile/admin/overtime-requests/reject-bulk', _rejectOvertimes),
  MockRoute('GET', '/mobile/admin/overtime-requests/{id}', _overtime),
  MockRoute('POST', '/mobile/admin/overtime-requests/{id}/calculate', _calculate),
  MockRoute('POST', '/mobile/admin/overtime-requests/{id}/approve', _approveOvertime),
  MockRoute('GET', '/mobile/admin/overtime-recap/summary', _overtimeRecap),
  MockRoute('GET', '/mobile/admin/overtime-recap/export', _export),
  MockRoute('GET', '/mobile/admin/payroll-recap', _payroll),
  MockRoute('GET', '/mobile/admin/payroll-recap/pdf', _export),
];

MockResponse _web(Object? data) =>
    MockResponse(200, {'success': true, 'message': 'OK', 'data': data});

/// Tolak 403 bila akun tidak punya ability itu.
MockUser _need(MockRequest r, String ability) {
  final u = r.user;
  final abilities = (u.admin?['abilities'] as List?) ?? const [];
  if (!abilities.contains(ability)) {
    throw MockResponse.error(403, 'Anda tidak memiliki akses ke data ini.', code: 'forbidden');
  }
  return u;
}

bool _isSuper(MockUser u) => u.admin?['role'] == 'Superadmin';

// ---------------------------------------------------------------------------
// Karyawan contoh sub unit Kebun Kertamanah (+ sub unit lain untuk Superadmin)
// ---------------------------------------------------------------------------

class _Emp {
  _Emp(this.id, this.name, this.position, this.group, this.status, this.subUnit,
      {this.clockIn, this.code, this.lateMin = 0, this.outside = false, this.bySupervisor});

  final String id;
  final String name;
  final String position;
  final String group;
  final String status; // Casual | PKWT | Tetap
  final String subUnit;
  String? clockIn;
  String? clockOut;
  String? code; // I | S (izin/sakit) — tidak absen
  int lateMin;
  bool outside;
  String? bySupervisor; // nama atasan yang mengabsenkan
  String? byAdmin;
}

final _emps = <_Emp>[
  _Emp('e201', 'Rina Marlina', 'Pemetik Teh', 'Regu Petik A', 'PKWT', 'Kebun Kertamanah', clockIn: '06:55'),
  _Emp('101', 'Siti Rahmawati', 'Pemetik Teh', 'Regu Petik A', 'Casual', 'Kebun Kertamanah', clockIn: '07:18', lateMin: 18),
  _Emp('e202', 'Dedi Kurniawan', 'Pemetik Teh', 'Regu Petik A', 'Tetap', 'Kebun Kertamanah', code: 'S'),
  _Emp('e203', 'Siti Nurhaliza', 'Pemetik Teh', 'Regu Petik A', 'Casual', 'Kebun Kertamanah', clockIn: '06:58', outside: true),
  _Emp('e204', 'Andi Saputra', 'Pemetik Teh', 'Regu Petik A', 'Casual', 'Kebun Kertamanah'),
  _Emp('e205', 'Yusuf Hidayat', 'Pemetik Teh', 'Regu Petik A', 'Casual', 'Kebun Kertamanah', clockIn: '06:50', bySupervisor: 'Dewi Lestari'),
  _Emp('e302', 'Lina Nurhayati', 'Pemetik Teh', 'Regu Petik B', 'Casual', 'Kebun Kertamanah'),
  _Emp('e303', 'Ujang Hidayat', 'Perawat Kebun', 'Regu Rawat', 'PKWT', 'Kebun Kertamanah'),
  _Emp('e304', 'Eka Pratiwi', 'Pemetik Teh', 'Regu Petik B', 'Casual', 'Kebun Kertamanah'),
  _Emp('e305', 'Sari Wulandari', 'Pemetik Teh', 'Regu Petik A', 'Casual', 'Kebun Kertamanah', clockIn: '07:01', bySupervisor: 'Budi Santoso'),
  _Emp('e401', 'Wawan Permana', 'Pemetik Teh', 'Regu Petik 1', 'Casual', 'Kebun Malabar', clockIn: '07:22', lateMin: 22),
  _Emp('e501', 'Neneng Lestari', 'Staf Loket', 'Loket', 'Casual', 'Unit Agrowisata', clockIn: '07:55'),
  _Emp('e601', 'Ujang Hermawan', 'Pemetik Teh', 'Regu Petik 2', 'Casual', 'Kebun Sedep', clockIn: '06:47', outside: true),
];

/// Superadmin: semua karyawan. Admin Sub Unit: karyawan dikelola saja
/// (boleh di sub unit lain; kosong sampai diisi Superadmin). Filter
/// sub_unit_id hanya menyaring, tidak pernah 403.
List<_Emp> _scope(MockUser u, [Map<String, dynamic>? query]) {
  final managed = u.managedEmployeeIds ?? const <String>[];
  final unit = query?['sub_unit_id']?.toString();
  return _emps
      .where((e) => _isSuper(u) || managed.contains(e.id))
      .where((e) => unit == null || unit.isEmpty || e.subUnit == unit)
      .toList();
}

Map<String, dynamic> _employee(_Emp e) => {
  'id': e.id,
  'name': e.name,
  'photo_url': null,
  'nik': '3.20.${e.id.hashCode.abs() % 100000}',
  'registration_number': null,
  'employment_status': 'Karyawan ${e.status}',
  'position_title': e.position,
  'division_name': null,
  'sub_unit': {'id': e.subUnit, 'name': e.subUnit},
  'placement_object_name': null,
  'work_group_name': e.group,
};

String _initials(String name) =>
    name.split(' ').where((w) => w.isNotEmpty).take(2).map((w) => w[0]).join();

Map<String, int> _counts(Iterable<_Emp> list) {
  final present = list.where((e) => e.clockIn != null).length;
  final late = list.where((e) => e.lateMin > 0).length;
  final permit = list.where((e) => e.code == 'I').length;
  final sick = list.where((e) => e.code == 'S').length;
  return {
    'present': present,
    'late': late,
    'permit_sick': permit + sick,
    'permit': permit,
    'sick': sick,
    'leave': 0,
    'not_clocked': list.where((e) => e.clockIn == null && e.code == null).length,
    'outside_area': list.where((e) => e.outside).length,
  };
}

/// GET /mobile/admin/overview
MockResponse _overview(MockRequest r) {
  final u = _need(r, 'rekap-hadir.lihat');
  final list = _scope(u);
  final units = {for (final e in list) e.subUnit};
  final abilities = (u.admin?['abilities'] as List?) ?? const [];
  return MockResponse.ok({
    'date': r.query['date'] ?? Fmt.apiDate(DateTime.now()),
    'role': u.admin?['role'],
    'sub_unit': u.admin?['sub_unit'],
    'sub_unit_count': units.length,
    'employee_count': list.length,
    'today': _counts(list),
    'by_sub_unit': [
      for (final unit in units.toList()..sort())
        {
          'id': unit,
          'name': unit,
          'employees': list.where((e) => e.subUnit == unit).length,
          ..._counts(list.where((e) => e.subUnit == unit)),
        },
    ],
    'pending': {
      'leave_requests': abilities.contains('pengajuan.verifikasi')
          ? _leaveRows.where((x) => x['status'] == 'pending_hr').length
          : null,
      'overtime_requests': abilities.contains('lembur.approval')
          ? _otRows.where((x) => x['status'] == 'pending_hr').length
          : null,
    },
  });
}

/// GET /mobile/admin/clock-candidates?clock_type=in|out&status=pending|all&search=
MockResponse _clockCandidates(MockRequest r) {
  final u = _need(r, 'absen-manual.kelola');
  final type = r.query['clock_type'] ?? 'in';
  final status = r.query['status'] ?? 'pending';
  final search = (r.query['search'] ?? '').toString().toLowerCase();
  final list = _scope(u, r.query);
  bool pending(_Emp e) => type == 'in'
      ? e.clockIn == null && e.code == null
      : e.clockIn != null && e.clockOut == null;
  final items = list
      .where((e) => status == 'all' || pending(e) || e.bySupervisor != null)
      .where((e) => search.isEmpty || e.name.toLowerCase().contains(search) || e.group.toLowerCase().contains(search))
      .toList();
  Map<String, dynamic> row(_Emp e) {
    final done = type == 'in' ? e.clockIn != null : e.clockOut != null;
    final locked = done || e.code != null;
    return {
      'employee_id': e.id,
      'name': e.name,
      'initials': _initials(e.name),
      'nik': null,
      'position_title': e.position,
      'sub_unit_name': e.subUnit,
      'work_group_name': e.group,
      'employment_status': 'Karyawan ${e.status}',
      'clock_in_at': e.clockIn,
      'clock_out_at': e.clockOut,
      'recorded_by': e.bySupervisor != null
          ? {'kind': 'supervisor', 'name': e.bySupervisor}
          : e.byAdmin != null
          ? {'kind': 'admin', 'name': e.byAdmin}
          : null,
      'locked': locked,
      'lock_reason': e.code != null ? 'on_leave' : (done ? 'already_clocked' : null),
      'lock_label': e.code != null
          ? 'Sedang izin/sakit'
          : !done
          ? null
          : e.bySupervisor != null
          ? 'Diabsenkan atasan (${e.bySupervisor}) · ${e.clockIn}'
          : 'Sudah absen · ${type == 'in' ? e.clockIn : e.clockOut}',
      'window': {'open': '07:30', 'close': '16:00', 'is_open': true},
    };
  }

  return MockResponse.ok({
    'date': Fmt.apiDate(DateTime.now()),
    'clock_type': type,
    'counts': {
      'not_clocked_in': list.where((e) => e.clockIn == null && e.code == null).length,
      'not_clocked_out': list.where((e) => e.clockIn != null && e.clockOut == null).length,
      'all': list.length,
    },
    'items': [for (final e in items) row(e)],
    'meta': {'page': 1, 'per_page': 50, 'total': items.length},
  });
}

/// POST /mobile/admin/clock { clock_type, employee_ids, latitude, longitude, reason }
MockResponse _clock(MockRequest r) {
  final u = _need(r, 'absen-manual.kelola');
  final b = r.body;
  final reason = (b['reason'] ?? '').toString().trim();
  if (reason.length < 5) {
    throw MockResponse.error(422, 'Alasan wajib diisi (5–500 karakter).', code: 'validation_failed');
  }
  final type = b['clock_type'];
  final now = DateTime.now();
  final hhmm = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  final scope = {for (final e in _scope(u)) e.id: e};
  final created = <Map<String, dynamic>>[];
  final skipped = <Map<String, dynamic>>[];
  for (final id in (b['employee_ids'] as List? ?? const []).map((e) => '$e')) {
    final e = scope[id];
    if (e == null) {
      skipped.add({'employee_id': id, 'name': '-', 'reason': 'not_found'});
    } else if (e.code != null) {
      skipped.add({'employee_id': id, 'name': e.name, 'reason': 'on_leave'});
    } else if (type == 'in' ? e.clockIn != null : e.clockOut != null) {
      skipped.add({'employee_id': id, 'name': e.name, 'reason': 'already_clocked'});
    } else {
      if (type == 'in') {
        e.clockIn = hhmm;
      } else {
        e.clockOut = hhmm;
      }
      e.byAdmin = u.name;
      created.add({'employee_id': id, 'name': e.name, 'manual_attendance_id': 'ma-$id'});
    }
  }
  return MockResponse.ok({
    'at': now.toIso8601String(),
    'clock_type': type,
    'location': {'name': 'Kantor Afdeling', 'inside': true, 'distance_m': 12},
    'created': created,
    'skipped': skipped,
  });
}

Map<String, dynamic> _recordJson(_Emp e, String date, {bool withEmployee = true}) {
  final absent = e.clockIn == null && e.code == null;
  return {
    'id': '${e.id}|$date',
    if (withEmployee) 'employee': _employee(e),
    'date': date,
    'mode': 'regular',
    'attendance_code': e.code ?? (e.clockIn == null ? null : 'K'),
    'source': e.clockIn == null ? null : 'mobile',
    'shift': {'code': 'P', 'name': 'Pagi', 'start': '07:00', 'end': '15:00'},
    'clock_in': e.clockIn == null && !absent
        ? null
        : {
            'time': e.clockIn,
            'note': absent
                ? {'code': 'absent', 'minutes': 0, 'label': 'Tidak Hadir'}
                : e.lateMin > 0
                ? {'code': 'late', 'minutes': e.lateMin, 'label': 'Terlambat'}
                : {'code': 'on_time', 'minutes': 0, 'label': 'Tepat Waktu'},
          },
    'clock_out': e.clockOut == null ? null : {'time': e.clockOut, 'note': null},
    'flags': [
      if (e.outside) 'outside_area',
      if (e.bySupervisor != null) 'by_supervisor',
      if (e.byAdmin != null) 'manual',
    ],
    'recorded_by': e.clockIn == null
        ? null
        : {
            'type': e.bySupervisor != null ? 'supervisor' : (e.byAdmin != null ? 'admin' : 'self'),
            'name': e.bySupervisor ?? e.byAdmin,
          },
  };
}

/// GET /mobile/admin/attendance-records (web)
MockResponse _records(MockRequest r) {
  final u = _need(r, 'rekap-hadir.lihat');
  final date = (r.query['date_from'] ?? Fmt.apiDate(DateTime.now())).toString();
  final search = (r.query['search'] ?? '').toString().toLowerCase();
  final note = r.query['clock_in_note'];
  final flag = r.query['flags'];
  final items = [
    for (final e in _scope(u, r.query))
      if (search.isEmpty || e.name.toLowerCase().contains(search) || e.group.toLowerCase().contains(search))
        _recordJson(e, date),
  ].where((x) {
    if (note == 'late') return (x['clock_in'] as Map?)?['note']?['code'] == 'late';
    if (note == 'absent') return (x['clock_in'] as Map?)?['note']?['code'] == 'absent';
    if (flag != null) return (x['flags'] as List).contains(flag);
    return true;
  }).toList();
  return _web({
    'items': items,
    'meta': {'current_page': 1, 'per_page': 50, 'total': items.length, 'last_page': 1},
  });
}

/// GET /mobile/admin/attendance-records/summary (web)
MockResponse _recap(MockRequest r) {
  final u = _need(r, 'rekap-hadir.lihat');
  final units = {for (final e in _scope(u)) e.subUnit}.toList()..sort();
  Map<String, dynamic> line(String name, int employees, num rate, int permit, int sick, int mangkir) => {
    'id': name, 'name': name, 'employees': employees, 'present': employees * 21, 'permit': permit,
    'sick': sick, 'leave': 0, 'attendance_rate': rate, 'without_notice': mangkir,
  };
  return _web({
    'attendance': {'rate': 94.2, 'present_days': 16204, 'scheduled_days': 17202},
    'absence': {'days': 574, 'rate': 3.3, 'permit': 312, 'sick': 188, 'leave': 0, 'without_notice': 74},
    'by_sub_unit': [
      for (final (i, name) in units.indexed) line(name, 142 - i * 20, 95.5 - i * 0.7, 42 + i * 5, 20 + i * 3, 8 + i * 2),
    ],
  });
}

/// GET /mobile/admin/employees/{id}/attendance-records?date_from&date_to (web)
MockResponse _employeeRecords(MockRequest r) {
  final u = _need(r, 'rekap-hadir.lihat');
  final e = _scope(u).where((x) => x.id == r.params['id']).firstOrNull;
  if (e == null) throw MockResponse.error(403, 'Anda tidak memiliki akses ke data ini.', code: 'forbidden');
  final from = DateTime.parse(r.query['date_from'].toString());
  final today = DateTime.now();
  final items = <Map<String, dynamic>>[];
  for (var d = DateTime(from.year, from.month + 1, 0); !d.isBefore(from); d = d.subtract(const Duration(days: 1))) {
    if (d.isAfter(today) || d.weekday == DateTime.sunday) continue;
    final date = Fmt.apiDate(d);
    final sick = d.day == 27;
    final late = d.day % 9 == 0;
    items.add({
      'id': '${e.id}|$date',
      'date': date,
      'attendance_code': sick ? 'S' : 'K',
      'shift': {'code': 'P', 'name': 'Pagi'},
      'clock_in': sick
          ? null
          : {'time': late ? '07:18' : '06:55', 'note': late ? {'code': 'late', 'minutes': 18, 'label': 'Terlambat'} : {'code': 'on_time', 'minutes': 0, 'label': 'Tepat Waktu'}},
      'clock_out': sick ? null : {'time': '16:05'},
      'flags': [if (d.day == 26) 'outside_area'],
      'recorded_by': sick ? null : {'type': d.day == 28 ? 'supervisor' : 'self', 'name': null},
    });
  }
  final present = items.where((x) => x['attendance_code'] == 'K').length;
  return _web({
    'summary': {
      'work_days': items.length,
      'present': present,
      'late': items.where((x) => (x['clock_in'] as Map?)?['note']?['code'] == 'late').length,
      'outside_area': items.where((x) => (x['flags'] as List).isNotEmpty).length,
      'permit_sick_leave': items.length - present,
      'absent': 0,
      'overtime_minutes': 180,
    },
    'items': items,
  });
}

// ---------------------------------------------------------------------------
// Approval Izin & Lembur (Superadmin)
// ---------------------------------------------------------------------------

final _leaveRows = <Map<String, dynamic>>[
  _leave('lv1', _emps[1], 'Izin Keperluan Keluarga · 3 hari', -1, 1, null, 'Dewi Lestari'),
  _leave('lv2', _emps[10], 'Izin Sakit · 2 hari', -3, -2, null, 'Asep Sunandar', attachment: 'surat-dokter.pdf'),
  _leave('lv3', _emps[11], 'Izin Keperluan Pribadi · 2 jam', -1, -1, ('13:00', '15:00'), 'Yayan Suryana'),
];

Map<String, dynamic> _leave(String id, _Emp e, String summary, int startOffset, int endOffset,
    (String, String)? time, String supervisor, {String? attachment}) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day + startOffset);
  final end = DateTime(now.year, now.month, now.day + endOffset);
  return {
    'id': id,
    'number': 'IZN/${now.year}/${id.toUpperCase()}',
    'type': 'permit',
    'employee': _employee(e),
    'summary': summary,
    'date_range': {'start': Fmt.apiDate(start), 'end': Fmt.apiDate(end)},
    'time_range': time == null ? null : {'start': time.$1, 'end': time.$2},
    'submitted_at': now.subtract(const Duration(days: 2)).toIso8601String(),
    'duration': {'days': time == null ? end.difference(start).inDays + 1 : 0, 'hours': time == null ? null : 2},
    'supervisor': {'name': supervisor, 'decision': 'approved', 'decided_at': now.subtract(const Duration(days: 1)).toIso8601String()},
    'attachments_count': attachment == null ? 0 : 1,
    'attachment_label': attachment,
    'status': 'pending_hr',
  };
}

MockResponse _list(List<Map<String, dynamic>> rows, MockRequest r) {
  final status = (r.query['status'] ?? 'pending_hr').toString();
  final items = rows.where((x) => x['status'] == status).toList();
  return _web({
    'items': items,
    'meta': {'current_page': 1, 'per_page': 50, 'total': items.length, 'last_page': 1},
  });
}

MockResponse _leaves(MockRequest r) {
  _need(r, 'pengajuan.verifikasi');
  return _list(_leaveRows, r);
}

/// Ubah status per id; yang tidak menunggu dilaporkan gagal.
({List<String> done, List<Map<String, dynamic>> failed}) _decide(
  List<Map<String, dynamic>> rows,
  MockRequest r,
  String status,
) {
  final done = <String>[];
  final failed = <Map<String, dynamic>>[];
  for (final id in (r.body['ids'] as List? ?? const []).map((e) => '$e')) {
    final row = rows.where((x) => x['id'] == id).firstOrNull;
    if (row == null || row['status'] != 'pending_hr') {
      failed.add({'id': id, 'message': 'Pengajuan sudah diproses.'});
      continue;
    }
    row['status'] = status;
    done.add(id);
  }
  return (done: done, failed: failed);
}

void _needReason(MockRequest r) {
  if ((r.body['reason'] ?? '').toString().trim().isEmpty) {
    throw MockResponse.error(422, 'Alasan penolakan wajib diisi.', code: 'validation_failed');
  }
}

MockResponse _verifyLeaves(MockRequest r) {
  _need(r, 'pengajuan.verifikasi');
  final d = _decide(_leaveRows, r, 'approved');
  return _web({'approved': [for (final id in d.done) {'id': id}], 'verified': d.done, 'failed': d.failed});
}

MockResponse _rejectLeaves(MockRequest r) {
  _need(r, 'pengajuan.verifikasi');
  _needReason(r);
  final d = _decide(_leaveRows, r, 'rejected');
  return _web({'rejected': d.done, 'failed': d.failed});
}

/// Upah sejam contoh: Rp110.000 × 25 ÷ 173.
const _hourly = 15896;

int _cost(int minutes) {
  final hours = minutes ~/ 60;
  if (hours <= 0) return 0;
  return (_hourly * 1.5 + (hours - 1) * _hourly * 2).round();
}

int _min(String t) => int.parse(t.split(':')[0]) * 60 + int.parse(t.split(':')[1]);

final _otRows = <Map<String, dynamic>>[
  _ot('ot1', 'b-1', _emps[1], '17:00', '19:00', '18:30', 'Memetik pucuk teh blok 12 sebelum hujan.'),
  _ot('ot2', 'b-1', _emps[3], '17:00', '19:00', '18:10', 'Memetik pucuk teh blok 12 sebelum hujan.'),
  _ot('ot3', 'b-1', _emps[0], '17:00', '19:00', '19:05', 'Mengawasi petik blok 12 & mencatat hasil timbang.'),
  _ot('ot4', 'b-2', _emps[10], '07:00', '10:00', '10:15', 'Pemupukan blok 7 sebelum musim hujan.',
      submitter: ('Asep Sunandar', 'Mandor Kebun'), supervisor: 'Rudi Hartono'),
];

Map<String, dynamic> _ot(String id, String batch, _Emp e, String start, String end, String clockOut, String reason,
    {(String, String) submitter = ('Dewi Lestari', 'Mandor Regu Petik'), String supervisor = 'Budi Santoso'}) {
  final now = DateTime.now();
  final date = DateTime(now.year, now.month, now.day - 1);
  final minutes = _min(end) - _min(start);
  return {
    'id': id,
    'number': 'LBR/${now.year}/${id.toUpperCase()}',
    'submitted_at': date.add(const Duration(hours: 20)).toIso8601String(),
    'employee': _employee(e),
    'date': Fmt.apiDate(date),
    'requested': {'start': start, 'end': end, 'duration_minutes': minutes},
    'approved': null,
    'clock_out_at': clockOut,
    'shift': {'code': 'P', 'name': 'Pagi', 'start': '07:00', 'end': '15:00'},
    'hourly_rate': _hourly,
    'requested_cost': _cost(minutes),
    'approved_cost': null,
    'cost_difference': null,
    'reason': reason,
    'approved_description': null,
    'batch_id': batch,
    'submitted_by': {'id': 'x', 'name': submitter.$1, 'position_title': submitter.$2},
    'supervisor': {'name': supervisor, 'decision': 'approved', 'decided_at': date.add(const Duration(hours: 21)).toIso8601String()},
    'status': 'pending_hr',
    'is_adjusted': false,
  };
}

Map<String, dynamic> _calc(int minutes) {
  final hours = minutes ~/ 60;
  return {
    'base_salary': 110000 * 25,
    'hourly_divisor': 173,
    'hourly_rate': _hourly,
    'first_hour': {'hours': hours >= 1 ? 1 : 0, 'multiplier': 1.5, 'amount': hours >= 1 ? (_hourly * 1.5).round() : 0},
    'next_hours': {'hours': hours > 1 ? hours - 1 : 0, 'multiplier': 2, 'amount': hours > 1 ? (hours - 1) * _hourly * 2 : 0},
    'total_before_rounding': _cost(minutes),
    'total': _cost(minutes),
  };
}

Map<String, dynamic> _otFind(MockRequest r) {
  final row = _otRows.where((x) => x['id'] == r.params['id']).firstOrNull;
  if (row == null) throw MockResponse.error(404, 'Pengajuan tidak ditemukan.', code: 'not_found');
  return row;
}

MockResponse _overtimes(MockRequest r) {
  _need(r, 'lembur.approval');
  return _list(_otRows, r);
}

MockResponse _overtime(MockRequest r) {
  _need(r, 'lembur.approval');
  final row = _otFind(r);
  return _web({
    ...row,
    'calculation': {
      'requested': _calc(row['requested']['duration_minutes']),
      'approved': row['approved'] == null ? null : _calc(row['approved']['duration_minutes']),
    },
  });
}

/// Validasi jam lembur seperti server: selesai > mulai, tidak melewati absen pulang.
int _checkedMinutes(Map<String, dynamic> row, String start, String end) {
  final minutes = _min(end) - _min(start);
  if (minutes <= 0) {
    throw MockResponse.error(422, 'Jam selesai harus setelah jam mulai', code: 'validation_failed');
  }
  if (_min(end) > _min(row['clock_out_at'])) {
    throw MockResponse.error(422, 'Jam selesai melewati absen pulang (${row['clock_out_at']})', code: 'validation_failed');
  }
  if (minutes > 240) {
    throw MockResponse.error(422, 'Lembur melebihi batas 4 jam per hari', code: 'validation_failed');
  }
  return minutes ~/ 60 * 60; // per jam penuh
}

MockResponse _calculate(MockRequest r) {
  _need(r, 'lembur.approval');
  final row = _otFind(r);
  final minutes = _checkedMinutes(row, r.body['start'], r.body['end']);
  return _web({
    'duration_minutes': minutes,
    'calculation': _calc(minutes),
    'cost': _cost(minutes),
    'cost_difference': _cost(minutes) - (row['requested_cost'] as int),
  });
}

MockResponse _approveOvertime(MockRequest r) {
  final u = _need(r, 'lembur.approval');
  final row = _otFind(r);
  if (row['status'] != 'pending_hr') {
    throw MockResponse.error(422, 'Pengajuan sudah diproses.', code: 'validation_failed');
  }
  final b = r.body;
  final start = (b['start'] ?? row['requested']['start']).toString();
  final end = (b['end'] ?? row['requested']['end']).toString();
  final desc = b['description']?.toString();
  final adjusted = start != row['requested']['start'] || end != row['requested']['end'] || (desc != null && desc != row['reason']);
  if (adjusted) {
    if (!((u.admin?['abilities'] as List?) ?? const []).contains('lembur.sesuaikan')) {
      throw MockResponse.error(403, 'Anda tidak memiliki akses ke data ini.', code: 'forbidden');
    }
    if ((b['adjustment_reason'] ?? '').toString().trim().isEmpty) {
      throw MockResponse.error(422, 'Alasan penyesuaian wajib diisi', code: 'validation_failed');
    }
  }
  final minutes = adjusted ? _checkedMinutes(row, start, end) : row['requested']['duration_minutes'] as int;
  row
    ..['status'] = 'approved'
    ..['approved'] = {'start': start, 'end': end, 'duration_minutes': minutes}
    ..['approved_cost'] = _cost(minutes)
    ..['approved_description'] = desc
    ..['is_adjusted'] = adjusted;
  return _web(row);
}

MockResponse _approveOvertimes(MockRequest r) {
  _need(r, 'lembur.approval');
  final d = _decide(_otRows, r, 'approved');
  for (final id in d.done) {
    final row = _otRows.firstWhere((x) => x['id'] == id);
    row['approved'] = row['requested'];
    row['approved_cost'] = row['requested_cost'];
  }
  return _web({
    'approved': [for (final id in d.done) {'id': id, 'cost': _otRows.firstWhere((x) => x['id'] == id)['approved_cost']}],
    'failed': d.failed,
    'totals': {'count': d.done.length, 'minutes': 0, 'cost': 0},
  });
}

MockResponse _rejectOvertimes(MockRequest r) {
  _need(r, 'lembur.approval');
  _needReason(r);
  final d = _decide(_otRows, r, 'rejected');
  return _web({'rejected': [for (final id in d.done) {'id': id}], 'failed': d.failed});
}

// ---------------------------------------------------------------------------
// Rekap Lembur & Upah, unduhan
// ---------------------------------------------------------------------------

MockResponse _overtimeRecap(MockRequest r) {
  final u = _need(r, 'lembur.rekap');
  final units = {for (final e in _scope(u)) e.subUnit}.toList()..sort();
  return _web({
    'total_minutes': 1284 * 60,
    'requested_minutes': 1320 * 60,
    'overtime_count': 386,
    'total_cost': 58400000,
    'employees_count': 214,
    'cost_by_sub_unit': [
      for (final (i, name) in units.indexed)
        {'id': name, 'name': name, 'cost': 11200000 - i * 900000, 'minutes': (246 - i * 20) * 60, 'employees_count': 41 - i * 3, 'overtime_count': 70 - i * 5},
    ],
  });
}

MockResponse _payroll(MockRequest r) {
  final u = _need(r, 'upah.kelola');
  final units = {for (final e in _scope(u)) e.subUnit}.toList()..sort();
  return MockResponse.ok({
    'period': r.query['period'],
    'is_locked': true,
    'employees': 812,
    'net': 2486300000,
    'gross': 2508000000,
    'base_pay': 2450000000,
    'overtime_pay': 58400000,
    'deductions': 21700000,
    'by_sub_unit': [
      for (final (i, name) in units.indexed)
        {'name': name, 'employees': 142 - i * 10, 'net': 431600000 + i * 30000000, 'base_pay': 420000000, 'overtime_pay': 11200000, 'deductions': 3600000},
    ],
  });
}

/// Unduhan: mockup tidak membuat xlsx/pdf asli.
MockResponse _export(MockRequest r) => MockResponse(200, {
  'mock': 'File unduhan contoh (mockup).',
  'path': r.path,
  'query': r.query,
});
