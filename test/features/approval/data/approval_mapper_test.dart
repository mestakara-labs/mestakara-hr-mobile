import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/approval/data/approval_mapper.dart';

void main() {
  test(
    'approvalListFromJson mengurai ringkasan, pengaju, dan isi pengajuan',
    () {
      final list = approvalListFromJson({
        'summary': {'pending': 1, 'pending_leave': 1},
        'items': [
          {
            'id': 7,
            'employee': {
              'name': 'Siti Aminah',
              'position_name': 'Pemetik Teh',
              'nik': '123',
              'sub_unit_name': 'Kebun A',
            },
            'request': {
              'id': 'L1',
              'kind': 'leave',
              'type': 'Cuti Tahunan',
              'start_date': '2026-11-11',
              'end_date': '2026-11-13',
              'duration_days': 3,
              'reason': 'Acara keluarga',
              'status': 'pending',
              'submitted_at': '2026-11-04T08:00:00',
            },
            'leave_balance_before': 9,
            'leave_balance_after': 6,
            'team_availability': [
              {'date': '2026-11-12', 'present': 6, 'total': 8},
            ],
          },
        ],
      });

      expect(list.summary.pending, 1);
      expect(list.summary.pendingPermit, 0);
      final item = list.items.single;
      expect(item.id, '7');
      expect(item.employeeName, 'Siti Aminah');
      expect(item.request.isLeave, isTrue);
      expect(item.request.durationDays, 3);
      expect(item.balanceAfter, 6);
      expect(item.teamDays.single.isTight, isTrue);
    },
  );
}
