import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/data/file_download.dart';
import 'package:mestakara_hr_mobile/features/admin/data/admin_mapper.dart';
import 'package:mestakara_hr_mobile/features/admin/data/admin_web_mapper.dart';
import 'package:mestakara_hr_mobile/features/admin/domain/admin_entities.dart';
import 'package:mestakara_hr_mobile/features/auth/data/auth_mapper.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_entities.dart';

void main() {
  test('rekap lembur: biaya null (Tetap & PKWT) tetap null, angka terbaca', () {
    final s = overtimeRecapFromJson({
      'total_minutes': 120,
      'overtime_count': 2,
      'total_cost': null,
      'employees_count': 1,
      'cost_by_sub_unit': [
        {'name': 'Kebun Kertamanah', 'cost': null, 'minutes': 120, 'employees_count': 1},
        {'name': 'Kebun Sedep', 'cost': 45000, 'minutes': 60, 'employees_count': 1},
      ],
    });
    expect(s.totalCost, isNull);
    expect(s.bySubUnit.first.cost, isNull);
    expect(s.bySubUnit.last.cost, 45000);
  });

  test('me.admin & capabilities admin terbaca', () {
    final a = adminAccessFromJson({
      'role': 'Admin Sub Unit',
      'sub_unit': {'id': 'su1', 'name': 'Kebun Kertamanah'},
      'abilities': ['rekap-hadir.lihat', 'absen-manual.kelola'],
    })!;
    expect(a.isSuperadmin, isFalse);
    expect(a.label, 'Admin Sub Unit · Kebun Kertamanah');
    expect(a.can(AdminAbility.manualClock), isTrue);
    expect(a.can(AdminAbility.payroll), isFalse);
    expect(adminAccessFromJson(null), isNull);

    final s = adminAccessFromJson({'role': 'Superadmin', 'sub_unit': null, 'abilities': []})!;
    expect(s.label, 'Superadmin SDM · Seluruh Sub Unit');

    final c = capabilitiesFromJson({'is_superadmin': true, 'can_submit_overtime': true});
    expect(c.isSuperadmin, isTrue);
    expect(c.canSubmitOvertime, isTrue);
  });

  test('overview: hitungan hari ini, per sub unit, pending null tanpa hak', () {
    final o = adminOverviewFromJson({
      'date': '2026-11-03',
      'sub_unit': {'id': 'su1', 'name': 'Kebun Kertamanah'},
      'sub_unit_count': 1,
      'employee_count': 142,
      'today': {'present': 118, 'late': 9, 'permit_sick': 6, 'not_clocked': 9, 'outside_area': 3},
      'by_sub_unit': [
        {'id': 'su1', 'name': 'Kebun Kertamanah', 'employees': 142, 'present': 118, 'late': 9, 'permit_sick': 6, 'not_clocked': 9},
      ],
      'pending': {'leave_requests': null, 'overtime_requests': 10},
    });
    expect(o.today.present, 118);
    expect(o.today.outsideArea, 3);
    expect(o.bySubUnit.single.employees, 142);
    expect(o.pendingLeave, isNull);
    expect(o.pendingOvertime, 10);
  });

  test('clock-candidates: baris terkunci & paginasi data.meta', () {
    final c = clockCandidatesFromJson({
      'date': '2026-11-03',
      'clock_type': 'in',
      'counts': {'not_clocked_in': 9, 'not_clocked_out': 118, 'all': 142},
      'items': [
        {
          'employee_id': 'e1', 'name': 'Sari Wulandari', 'initials': 'SW', 'locked': true,
          'lock_reason': 'already_clocked', 'lock_label': 'Diabsenkan atasan (Budi S.) · 07:01',
          'recorded_by': {'kind': 'supervisor', 'name': 'Budi Santoso'},
          'window': {'open': '07:30', 'close': '08:10', 'is_open': true},
        },
      ],
      'meta': {'page': 1, 'per_page': 50, 'total': 9},
    }, null);
    expect(c.notClockedIn, 9);
    expect(c.total, 9);
    final e = c.items.single;
    expect(e.locked, isTrue);
    expect(e.lockLabel, contains('Diabsenkan atasan'));
    expect(e.recordedBy?.kind, 'supervisor');
    expect(e.windowIsOpen, isTrue);
  });

  test('absen oleh admin: body & hasil (dibuat / dilewati)', () {
    final body = adminClockToJson(const AdminClockSubmission(
      clockType: 'in',
      employeeIds: ['e1', 'e2'],
      latitude: -6.77,
      longitude: 107.61,
      accuracyM: 9,
      reason: 'Tidak membawa HP – baterai habis',
    ));
    expect(body['employee_ids'], ['e1', 'e2']);
    expect(body['accuracy_m'], 9);

    final r = adminClockResultFromJson({
      'at': '2026-11-03T07:58:00+07:00',
      'clock_type': 'in',
      'location': {'name': 'Kantor Afdeling', 'inside': true, 'distance_m': 12},
      'created': [{'employee_id': 'e1', 'name': 'Andi', 'manual_attendance_id': 'm1'}],
      'skipped': [{'employee_id': 'e2', 'name': 'Lina', 'reason': 'on_leave'}],
    });
    expect(r.createdNames, ['Andi']);
    expect(r.skipped.single.reason, 'on_leave');
    expect(r.locationName, 'Kantor Afdeling');
  });

  test('web: baris absensi, item izin & lembur, paginasi data.meta', () {
    final page = pagedFromJson({
      'items': [
        {
          'id': 'e1|2026-11-03',
          'employee': {
            'id': 'e1', 'name': 'Siti Rahmawati', 'employment_status': 'Karyawan Casual',
            'position_title': 'Pemetik Teh', 'sub_unit': {'id': 's', 'name': 'Kebun Kertamanah'},
          },
          'date': '2026-11-03',
          'attendance_code': 'K',
          'clock_in': {'time': '07:18', 'note': {'code': 'late', 'minutes': 18, 'label': 'Terlambat'}},
          'clock_out': null,
          'flags': ['outside_area'],
          'recorded_by': {'type': 'self', 'name': null},
        },
      ],
      'meta': {'current_page': 1, 'per_page': 50, 'total': 120, 'last_page': 3},
    }, attendanceRecordFromJson);
    expect(page.hasMore, isTrue);
    final rec = page.items.single;
    expect(rec.employee?.statusShort, 'Casual');
    expect(rec.employee?.initials, 'SR');
    expect(rec.clockInNote?.minutes, 18);
    expect(rec.flags, ['outside_area']);

    final ot = overtimeApprovalFromJson({
      'id': 'r1',
      'employee': {'id': 'e1', 'name': 'Siti Nurhaliza'},
      'date': '2026-11-02',
      'requested': {'start': '17:00', 'end': '19:00', 'duration_minutes': 120},
      'approved': null,
      'clock_out_at': '18:10',
      'hourly_rate': null,
      'requested_cost': null,
      'batch_id': 'b1',
      'submitted_by': {'id': 'm', 'name': 'Dewi Lestari', 'position_title': 'Mandor'},
      'status': 'pending_hr',
      'is_adjusted': false,
      'calculation': {'requested': null, 'approved': null},
    });
    expect(ot.endsAfterClockOut, isTrue);
    expect(ot.requestedCost, isNull); // tanpa upah.kelola
    expect(ot.submittedByName, 'Dewi Lestari');
    expect(ot.calcRequested, isNull);
  });

  test('hasil bulk: id polos maupun {id}', () {
    expect(adminBulkFromJson({'rejected': ['a', 'b'], 'failed': []}, 'rejected').done, 2);
    final r = adminBulkFromJson({
      'approved': [{'id': 'a', 'cost': 1}],
      'failed': [{'id': 'b', 'message': 'Sudah diproses.'}],
    }, 'approved');
    expect(r.done, 1);
    expect(r.failed, ['Sudah diproses.']);
  });

  test('nama file dari Content-Disposition', () {
    expect(
      fileNameFromDisposition('attachment; filename="Rekap Lembur 2026-10-01 sd 2026-10-31.xlsx"'),
      'Rekap Lembur 2026-10-01 sd 2026-10-31.xlsx',
    );
    expect(
      fileNameFromDisposition("attachment; filename*=UTF-8''Daftar%20Upah%202026-10.pdf"),
      'Daftar Upah 2026-10.pdf',
    );
    expect(fileNameFromDisposition(null), isNull);
  });
}
