import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/leave/data/leave_mapper.dart';
import 'package:mestakara_hr_mobile/features/leave/domain/leave_entities.dart';
import 'package:mestakara_hr_mobile/shared/data/leave_request_mapper.dart';

void main() {
  test('leaveSummaryFromJson membaca kontrak baru (tanpa saldo)', () {
    final s = leaveSummaryFromJson({
      'year': 2026,
      'leave_days_used': 4,
      'permit_days_used': 2,
      'pending_days': 3,
      'by_type': [
        {'name': 'Cuti Tahunan', 'days': 4},
        {'name': 'Sakit', 'days': 2},
      ],
      'permits_this_month': 1,
      'min_notice_days': 3,
    });
    expect(s.leaveDaysUsed, 4);
    expect(s.permitDaysUsed, 2);
    expect(s.pendingDays, 3);
    expect(s.byType.map((t) => '${t.name}:${t.days}:${t.hours}'), [
      'Cuti Tahunan:4:0',
      'Sakit:2:0',
    ]);
    expect(s.permitsThisMonth, 1);
    expect(s.minNoticeDays, 3);
  });

  test('leaveSummaryFromJson tahan field kosong', () {
    final s = leaveSummaryFromJson({'year': 2026});
    expect(s.byType, isEmpty);
    expect(s.leaveDaysUsed, 0);
  });

  test('leaveRequestFromJson membaca stage (pending_hr)', () {
    final r = leaveRequestFromJson({
      'id': 'uuid-1',
      'kind': 'leave',
      'type': 'Cuti Tahunan',
      'start_date': '2026-11-23',
      'end_date': '2026-11-24',
      'status': 'pending',
      'stage': 'pending_hr',
    });
    expect(r.isPending, isTrue);
    expect(r.isWaitingHr, isTrue);
  });

  test('leaveTypeFromJson', () {
    final t = leaveTypeFromJson({
      'id': 7,
      'group': 'permit',
      'name': 'Sakit',
      'attendance_code': 'S',
      'unit': 'day',
      'attachment_rule': 'required_over_days',
      'attachment_over_days': 1,
    });
    expect(t.id, '7');
    expect(t.isLeave, isFalse);
    expect(t.isHourly, isFalse);
    expect(t.attachmentRequired(2), isTrue);
  });

  test('leaveSubmissionToFields mengirim leave_type_id, kind, dan type', () {
    const type = LeaveType(
      id: 'lt-4',
      group: 'permit',
      name: 'Datang Terlambat',
      attendanceCode: 'K',
      unit: 'hour',
      attachmentRule: 'optional',
    );
    final f = leaveSubmissionToFields(
      LeaveSubmission(
        leaveType: type,
        startDate: DateTime(2026, 11, 18),
        endDate: DateTime(2026, 11, 18),
        startTime: '08:00',
        endTime: '10:00',
        reason: 'Antar anak',
      ),
    );
    expect(f['leave_type_id'], 'lt-4');
    expect(f['kind'], 'permit');
    expect(f['type'], 'Datang Terlambat');
    expect(f['all_day'], '0');
    expect(f['start_time'], '08:00');
  });
}
