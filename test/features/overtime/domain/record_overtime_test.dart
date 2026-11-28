import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/overtime/domain/overtime_entities.dart';
import 'package:mestakara_hr_mobile/features/overtime/domain/overtime_repository.dart';
import 'package:mestakara_hr_mobile/features/overtime/domain/usecases/record_overtime.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements OvertimeRepository {}

OvertimeSubmission _submission(
  String description, {
  List<String> ids = const ['e1'],
  String end = '18:00',
}) => OvertimeSubmission(
  employeeIds: ids,
  date: DateTime(2026, 11, 16),
  startTime: '16:00',
  endTime: end,
  description: description,
);

void main() {
  group('validateOvertimeSubmission', () {
    test('keterangan kosong ditolak', () {
      expect(
        validateOvertimeSubmission(_submission('')),
        'Keterangan wajib diisi.',
      );
    });

    test('keterangan hanya spasi ditolak', () {
      expect(
        validateOvertimeSubmission(_submission('   ')),
        'Keterangan wajib diisi.',
      );
    });

    test('tanpa karyawan dipilih ditolak', () {
      expect(
        validateOvertimeSubmission(_submission('Rekap', ids: const [])),
        'Pilih minimal satu karyawan.',
      );
    });

    test('jam selesai sebelum mulai ditolak', () {
      expect(
        validateOvertimeSubmission(_submission('Rekap', end: '15:00')),
        'Jam selesai harus setelah jam mulai.',
      );
    });

    test('overtimeMinutes', () {
      expect(overtimeMinutes('17:00', '19:30'), 150);
      expect(overtimeMinutes('salah', '19:30'), 0);
    });

    test('keterangan terisi lolos', () {
      expect(validateOvertimeSubmission(_submission('Rekap absensi')), isNull);
    });
  });

  group('RecordOvertime', () {
    late _MockRepo repo;

    setUpAll(() => registerFallbackValue(_submission('-')));
    setUp(() => repo = _MockRepo());

    test('isian tidak valid -> ValidationFailure, tidak dikirim', () async {
      final r = await RecordOvertime(repo)(_submission(''));
      expect((r as Err).failure, isA<ValidationFailure>());
      verifyNever(() => repo.create(any()));
    });

    test('isian valid -> diteruskan ke repository', () async {
      when(() => repo.create(any())).thenAnswer(
        (_) async => const Ok(OvertimeConflicted([])),
      );
      final r = await RecordOvertime(repo)(_submission('Rekap absensi'));
      expect(r, isA<Ok<OvertimeSubmitOutcome>>());
      verify(() => repo.create(any())).called(1);
    });
  });
}
