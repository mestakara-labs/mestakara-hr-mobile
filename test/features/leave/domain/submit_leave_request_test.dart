import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/leave/domain/leave_entities.dart';
import 'package:mestakara_hr_mobile/features/leave/domain/leave_repository.dart';
import 'package:mestakara_hr_mobile/features/leave/domain/usecases/submit_leave_request.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements LeaveRepository {}

// Senin 16 Nov 2026 – Jumat 20 Nov 2026; Sabtu 21, Minggu 22.
final _mon = DateTime(2026, 11, 16);
final _fri = DateTime(2026, 11, 20);
final _sat = DateTime(2026, 11, 21);
final _sun = DateTime(2026, 11, 22);

LeaveSubmission _leave({
  DateTime? start,
  DateTime? end,
  String reason = 'Acara keluarga',
}) => LeaveSubmission(
  kind: 'leave',
  type: 'Cuti Tahunan',
  startDate: start ?? _mon,
  endDate: end ?? _mon,
  allDay: true,
  reason: reason,
);

LeaveSubmission _permit({
  String type = 'Keperluan Keluarga',
  DateTime? end,
  bool allDay = true,
  String? startTime,
  String? endTime,
  List<int>? attachment,
}) => LeaveSubmission(
  kind: 'permit',
  type: type,
  startDate: _mon,
  endDate: end ?? _mon,
  allDay: allDay,
  startTime: startTime,
  endTime: endTime,
  reason: 'Keterangan',
  attachmentBytes: attachment,
);

void main() {
  group('validateLeaveSubmission', () {
    test('cuti valid -> null', () {
      expect(validateLeaveSubmission(_leave()), isNull);
    });

    test('tanggal selesai sebelum mulai', () {
      expect(
        validateLeaveSubmission(_leave(start: _fri, end: _mon)),
        'Tanggal selesai tidak boleh sebelum tanggal mulai.',
      );
    });

    test('cuti di akhir pekan saja', () {
      expect(
        validateLeaveSubmission(_leave(start: _sat, end: _sun)),
        'Rentang tanggal tidak berisi hari kerja.',
      );
    });

    test('alasan cuti kosong', () {
      expect(
        validateLeaveSubmission(_leave(reason: '  ')),
        'Alasan cuti wajib diisi.',
      );
    });

    test('izin per jam dengan jam selesai sebelum mulai', () {
      expect(
        validateLeaveSubmission(
          _permit(allDay: false, startTime: '10:00', endTime: '08:00'),
        ),
        'Jam selesai harus setelah jam mulai.',
      );
    });

    test('izin sakit > 1 hari tanpa surat dokter', () {
      expect(
        validateLeaveSubmission(_permit(type: 'Sakit', end: _fri)),
        contains('surat keterangan dokter'),
      );
    });

    test('izin sakit > 1 hari dengan surat dokter -> null', () {
      expect(
        validateLeaveSubmission(
          _permit(type: 'Sakit', end: _fri, attachment: [1, 2, 3]),
        ),
        isNull,
      );
    });
  });

  test('countWorkDays melewati Sabtu & Minggu', () {
    expect(countWorkDays(_mon, _sun), 5);
    expect(countWorkDays(_sat, _sun), 0);
  });

  test('permitHours dibulatkan ke atas', () {
    expect(permitHours('08:00', '10:30'), 3);
    expect(permitHours('10:00', '08:00'), lessThanOrEqualTo(0));
    expect(permitHours('salah', '10:00'), 0);
  });

  test('leaveWarnings: kurang dari H-3 dan melebihi sisa cuti', () {
    const summary = LeaveSummary(
      year: 2026,
      annualQuota: 12,
      annualRemaining: 2,
      annualUsed: 10,
      pendingDays: 0,
      permitsThisMonth: 0,
      minNoticeDays: 3,
    );
    final warnings = leaveWarnings(
      summary: summary,
      type: 'Cuti Tahunan',
      start: _mon,
      end: _fri,
      today: _mon,
    );
    expect(warnings, hasLength(2));
  });

  group('SubmitLeaveRequest', () {
    late _MockRepo repo;

    setUpAll(() => registerFallbackValue(_leave()));
    setUp(() => repo = _MockRepo());

    test('isian tidak valid -> ValidationFailure, repository tidak dipanggil',
        () async {
      final r = await SubmitLeaveRequest(repo)(_leave(reason: ''));
      expect((r as Err).failure, isA<ValidationFailure>());
      verifyNever(() => repo.submit(any()));
    });

    test('isian valid -> diteruskan ke repository', () async {
      when(() => repo.submit(any())).thenAnswer((_) async => const Ok(null));
      final r = await SubmitLeaveRequest(repo)(_leave());
      expect(r, isA<Ok<void>>());
      verify(() => repo.submit(any())).called(1);
    });
  });
}
