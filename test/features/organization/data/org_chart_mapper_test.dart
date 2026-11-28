import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/organization/data/organization_mapper.dart';

void main() {
  test('orgChartFromJson: atasan berjenjang, saya, bawahan langsung', () {
    Map<String, dynamic> p(String id, String name, String title, String badge, {bool direct = false}) => {
      'employee_id': id,
      'name': name,
      'initials': name.substring(0, 2).toUpperCase(),
      'position_title': title,
      'brm_level': 5,
      'employment_status': 'Tetap',
      'badge': badge,
      'is_direct_supervisor': direct,
    };
    final c = orgChartFromJson({
      'title': 'Regu Petik A · Kebun Kertamanah',
      'supervisors': [
        p('1', 'Agus Permadi', 'Asisten Kebun', 'Tetap'),
        p('2', 'Budi Santoso', 'Mandor Kebun', 'Tetap', direct: true),
      ],
      'me': p('3', 'Dewi Lestari', 'Mandor Regu Petik', 'BRM-5'),
      'subordinates': [p('4', 'Siti Rahmawati', 'Pemetik Teh', 'Casual')],
      'direct_subordinate_count': 1,
      'source_note': 'Data dari Master Organisasi',
    });
    expect(c.supervisors.map((s) => s.name), ['Agus Permadi', 'Budi Santoso']);
    expect(c.supervisors.last.isDirectSupervisor, isTrue);
    expect(c.me.badge, 'BRM-5');
    expect(c.subordinates.single.badge, 'Casual');
    expect(c.directSubordinateCount, 1);
  });
}
