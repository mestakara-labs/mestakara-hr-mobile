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
      expect(item.teamDays.single.isTight, isTrue);
    },
  );

  test('request.overtime & hasil decide-bulk terbaca', () {
    final item = approvalItemFromJson({
      'id': 'r1',
      'employee': {'name': 'Rina'},
      'request': {
        'id': 'r1',
        'kind': 'overtime',
        'type': 'Lembur',
        'start_date': '2026-11-02',
        'end_date': '2026-11-02',
        'status': 'pending',
        'submitted_at': '2026-11-02T20:00:00',
        'overtime': {
          'batch_id': 'b1',
          'batch_size': 3,
          'submitted_by': {'employee_id': 'e1', 'name': 'Dewi Lestari'},
          'type': 'Reguler',
          'is_adjusted': false,
        },
      },
    });
    expect(item.overtime?.batchId, 'b1');
    expect(item.overtime?.batchSize, 3);
    expect(item.overtime?.submittedByName, 'Dewi Lestari');

    final bulk = bulkDecisionFromJson({
      'decided': ['r1', 'r2'],
      'failed': [
        {'id': 'r3', 'code': 'already_decided', 'message': 'Sudah diputuskan.'},
      ],
    });
    expect(bulk.decided, ['r1', 'r2']);
    expect(bulk.failed, ['Sudah diputuskan.']);
  });
}
