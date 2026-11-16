import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/domain/proxy_attendance_entities.dart';
import 'package:mestakara_hr_mobile/features/proxy_attendance/domain/usecases/subordinate_selection.dart';

import '../fixtures.dart';

void main() {
  group('eventTypeForFilter', () {
    test('"Belum pulang" -> pulang', () {
      expect(eventTypeForFilter(SubordinateFilter.notClockedOut), ProxyEventType.clockOut);
    });

    test('"Belum masuk" dan "Semua" -> masuk', () {
      expect(eventTypeForFilter(SubordinateFilter.notClockedIn), ProxyEventType.clockIn);
      expect(eventTypeForFilter(SubordinateFilter.all), ProxyEventType.clockIn);
    });
  });

  group('selectableSubordinates', () {
    final andi = subordinate('1', 'Andi Saputra');
    final sari = subordinate('2', 'Sari Dewi', clockIn: clockAt(7));
    final tono = subordinate('3', 'Tono', clockIn: clockAt(7), clockOut: clockAt(16));

    test('masuk: yang sudah absen masuk dilewati', () {
      final result = selectableSubordinates([andi, sari, tono], ProxyEventType.clockIn);
      expect(result.map((s) => s.id), ['1']);
    });

    test('pulang: yang sudah absen pulang dilewati', () {
      final result = selectableSubordinates([andi, sari, tono], ProxyEventType.clockOut);
      expect(result.map((s) => s.id), ['1', '2']);
    });

    test('daftar kosong -> kosong', () {
      expect(selectableSubordinates([], ProxyEventType.clockIn), isEmpty);
    });
  });

  group('defaultEventType', () {
    test('ada yang belum absen masuk -> masuk', () {
      final chosen = [subordinate('1', 'A', clockIn: clockAt(7)), subordinate('2', 'B')];
      expect(defaultEventType(chosen), ProxyEventType.clockIn);
    });

    test('semua sudah absen masuk -> pulang', () {
      final chosen = [
        subordinate('1', 'A', clockIn: clockAt(7)),
        subordinate('2', 'B', clockIn: clockAt(8)),
      ];
      expect(defaultEventType(chosen), ProxyEventType.clockOut);
    });
  });

  test('Subordinate.isDoneFor & clockFor mengikuti jenis absen', () {
    final s = subordinate('1', 'A', clockIn: clockAt(7));
    expect(s.isDoneFor(ProxyEventType.clockIn), isTrue);
    expect(s.isDoneFor(ProxyEventType.clockOut), isFalse);
    expect(s.clockFor(ProxyEventType.clockIn)!.byName, 'Budi S.');
    expect(s.clockFor(ProxyEventType.clockOut), isNull);
  });
}
