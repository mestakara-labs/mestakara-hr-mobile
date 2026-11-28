import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/approval/domain/approval_entities.dart';
import 'package:mestakara_hr_mobile/features/leave/domain/leave_entities.dart';
import 'package:mestakara_hr_mobile/shared/labels/leave_request_labels.dart';

LeaveRequest _r(String kind, String type, {bool allDay = true}) => LeaveRequest(
  id: '1',
  kind: kind,
  type: type,
  startDate: DateTime(2026, 11, 20),
  endDate: DateTime(2026, 11, 20),
  allDay: allDay,
  durationDays: 1,
  durationHours: 2,
  reason: '-',
  status: 'pending',
  submittedAt: DateTime(2026, 11, 20),
);

void main() {
  test('judul & badge per kelompok pengajuan', () {
    expect(_r('leave', 'Cuti Tahunan').title, 'Cuti Tahunan · 1 hari');
    expect(_r('permit', 'Sakit').title, 'Izin Sakit · 1 hari');
    // Server mengirim lembur ke daftar persetujuan (kind 'overtime').
    final ot = _r('overtime', 'Lembur', allDay: false);
    expect(ot.title, 'Lembur · 2 jam');
    expect(ot.kindName, 'Lembur');
    expect(_r('field_duty', 'Dinas Luar').kindName, 'Dinas Luar');
    expect(_r('permit', 'Sakit').kindName, 'Izin');
  });

  test('ringkasan persetujuan menyebut lembur bila ada', () {
    const s = ApprovalSummary(
      pending: 3,
      pendingLeave: 1,
      pendingPermit: 1,
      pendingOvertime: 1,
      approvedThisMonth: 0,
      rejectedThisMonth: 0,
      teamOnLeaveToday: 0,
    );
    // Cuti hanya muncul untuk data lama dari server.
    expect(s.breakdown, '1 cuti, 1 izin, 1 lembur');
  });

  test('ringkasan persetujuan tanpa cuti bila tidak ada', () {
    const s = ApprovalSummary(
      pending: 2,
      pendingLeave: 0,
      pendingPermit: 2,
      pendingOvertime: 0,
      approvedThisMonth: 0,
      rejectedThisMonth: 0,
      teamOnLeaveToday: 0,
    );
    expect(s.breakdown, '2 izin');
  });
}
