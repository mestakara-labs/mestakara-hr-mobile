import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/schedule/domain/schedule_entities.dart';

ScheduleDay _day(DateTime date) => ScheduleDay(
  date: date,
  shiftCode: 'P',
  shiftName: 'Pagi',
  isOff: false,
  checkinOpen: '07:30',
);

void main() {
  test('at menggabungkan tanggal jadwal dengan jam "HH:mm"', () {
    final day = _day(DateTime(2026, 11, 17));
    expect(day.at('07:30'), DateTime(2026, 11, 17, 7, 30));
    expect(day.at(null), isNull);
  });

  test('dayOf mencocokkan tanggal tanpa melihat jam', () {
    final range = ScheduleRange(
      workGroupName: 'Regu',
      locationNames: const [],
      days: [_day(DateTime(2026, 11, 17)), _day(DateTime(2026, 11, 18))],
      holidays: const [],
    );
    expect(range.dayOf(DateTime(2026, 11, 18, 13, 5))?.date, DateTime(2026, 11, 18));
    expect(range.dayOf(DateTime(2026, 11, 19)), isNull);
  });
}
