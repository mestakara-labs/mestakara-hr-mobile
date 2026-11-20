import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/formatters.dart';

void main() {
  test('apiDateTime selalu menyertakan offset zona waktu', () {
    final t = DateTime(2026, 11, 20, 21, 42, 26);
    final s = Fmt.apiDateTime(t);
    expect(s, matches(RegExp(r'^2026-11-20T21:42:26[+-]\d\d:\d\d$')));
  });

  test('apiDateTime menunjuk instan yang sama (tidak bergeser jam)', () {
    final t = DateTime(2026, 11, 20, 21, 42, 26);
    expect(DateTime.parse(Fmt.apiDateTime(t)).isAtSameMomentAs(t), isTrue);
  });

  test('apiDateTime dari waktu UTC ditulis dalam jam lokal', () {
    final utc = DateTime.utc(2026, 11, 20, 14, 42, 26);
    expect(DateTime.parse(Fmt.apiDateTime(utc)).isAtSameMomentAs(utc), isTrue);
  });
}
