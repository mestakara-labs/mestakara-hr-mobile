import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/notifications/data/notifications_mapper.dart';
import 'package:mestakara_hr_mobile/features/notifications/domain/notifications_entities.dart';

AppNotification _slip(String id, String period, DateTime at, {bool read = false}) =>
    AppNotification(
      id: id,
      type: 'payslip_published',
      title: 'Slip upah tersedia',
      body: 'Slip upah periode $period sudah bisa dilihat.',
      createdAt: at,
      isRead: read,
      period: period,
    );

void main() {
  test('mapper membaca data.period untuk payslip_published', () {
    final n = appNotificationFromJson({
      'id': 9,
      'type': 'payslip_published',
      'title': 'Slip upah tersedia',
      'body': '-',
      'data': {'period': '2026-10'},
      'created_at': '2026-11-02T08:00:00+07:00',
      'is_read': false,
    });
    expect(n.period, '2026-10');
    expect(n.opensPayslip, isTrue);
  });

  test('mapper tahan data kosong / bukan map', () {
    expect(appNotificationFromJson({'id': 1, 'data': null}).period, isNull);
    expect(appNotificationFromJson({'id': 1, 'data': []}).period, isNull);
  });

  test('slip ganda periode sama digabung: sisa yang terbaru, urutan tetap', () {
    final other = AppNotification(
      id: 'x',
      type: 'period_lock',
      title: 'Periode dikunci',
      body: '-',
      createdAt: DateTime(2026, 11, 3),
      isRead: true,
    );
    final items = collapsePayslipDuplicates([
      _slip('new', '2026-10', DateTime(2026, 11, 5), read: true),
      other,
      _slip('old', '2026-10', DateTime(2026, 11, 2), read: true),
      _slip('sep', '2026-09', DateTime(2026, 10, 2), read: true),
    ]);
    expect(items.map((n) => n.id), ['new', 'x', 'sep']);
  });

  test('gabungan dianggap belum dibaca bila salah satunya belum dibaca', () {
    final items = collapsePayslipDuplicates([
      _slip('new', '2026-10', DateTime(2026, 11, 5), read: true),
      _slip('old', '2026-10', DateTime(2026, 11, 2)),
    ]);
    expect(items.single.id, 'new');
    expect(items.single.isRead, isFalse);
    expect(items.single.period, '2026-10');
  });
}
