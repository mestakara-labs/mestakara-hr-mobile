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

// Jenis meniru seed backend (Bagian F1).
const _annual = LeaveType(
  id: 'lt-1',
  group: 'leave',
  name: 'Cuti Tahunan',
  attendanceCode: 'C',
  unit: 'workday',
  attachmentRule: 'optional',
);
const _sick = LeaveType(
  id: 'lt-2',
  group: 'permit',
  name: 'Sakit',
  attendanceCode: 'S',
  unit: 'day',
  attachmentRule: 'required_over_days',
  attachmentOverDays: 1,
);
const _family = LeaveType(
  id: 'lt-3',
  group: 'permit',
  name: 'Keperluan Keluarga',
  attendanceCode: 'I',
  unit: 'day',
  attachmentRule: 'optional',
);
const _late = LeaveType(
  id: 'lt-4',
  group: 'permit',
  name: 'Datang Terlambat',
  attendanceCode: 'K',
  unit: 'hour',
  attachmentRule: 'none',
);
const _maternity = LeaveType(
  id: 'lt-7',
  group: 'leave',
  name: 'Cuti Melahirkan',
  attendanceCode: 'C',
  unit: 'day',
  attachmentRule: 'required',
);

LeaveSubmission _leave({
  LeaveType type = _annual,
  DateTime? start,
  DateTime? end,
  String reason = 'Acara keluarga',
  List<int>? attachment,
}) => LeaveSubmission(
  leaveType: type,
  startDate: start ?? _mon,
  endDate: end ?? _mon,
  reason: reason,
  attachmentBytes: attachment,
);

LeaveSubmission _permit({
  LeaveType type = _family,
  DateTime? end,
  String? startTime,
  String? endTime,
  List<int>? attachment,
}) => LeaveSubmission(
  leaveType: type,
  startDate: _mon,
  endDate: end ?? _mon,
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

    test('cuti hari kerja di akhir pekan saja', () {
      expect(
        validateLeaveSubmission(_leave(start: _sat, end: _sun)),
        'Rentang tanggal tidak berisi hari kerja.',
      );
    });

    test('jenis satuan hari kalender boleh di akhir pekan', () {
      expect(
        validateLeaveSubmission(_permit(type: _sick).copyStart(_sat, _sat)),
        isNull,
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
          _permit(type: _late, startTime: '10:00', endTime: '08:00'),
        ),
        'Jam selesai harus setelah jam mulai.',
      );
    });

    test('izin per jam valid -> null, allDay false', () {
      final s = _permit(type: _late, startTime: '08:00', endTime: '10:00');
      expect(validateLeaveSubmission(s), isNull);
      expect(s.allDay, isFalse);
    });

    test('required_over_days: sakit > 1 hari tanpa lampiran ditolak', () {
      expect(
        validateLeaveSubmission(_permit(type: _sick, end: _fri)),
        'Sakit lebih dari 1 hari wajib melampirkan dokumen pendukung.',
      );
    });

    test('required_over_days: sakit 1 hari tanpa lampiran -> null', () {
      expect(validateLeaveSubmission(_permit(type: _sick)), isNull);
    });

    test('required_over_days: sakit > 1 hari dengan lampiran -> null', () {
      expect(
        validateLeaveSubmission(
          _permit(type: _sick, end: _fri, attachment: [1, 2, 3]),
        ),
        isNull,
      );
    });

    test('required: lampiran selalu wajib', () {
      expect(
        validateLeaveSubmission(_leave(type: _maternity)),
        'Cuti Melahirkan wajib melampirkan dokumen pendukung.',
      );
    });
  });

  group('LeaveType', () {
    test('attachmentRequired mengikuti aturan', () {
      expect(_family.attachmentRequired(10), isFalse);
      expect(_sick.attachmentRequired(1), isFalse);
      expect(_sick.attachmentRequired(2), isTrue);
      expect(_maternity.attachmentRequired(1), isTrue);
    });

    test('allowsAttachment false hanya untuk none', () {
      expect(_late.allowsAttachment, isFalse);
      expect(_family.allowsAttachment, isTrue);
    });
  });

  test('leaveDays mengikuti satuan jenis', () {
    expect(leaveDays(_annual, _mon, _sun), 5); // hari kerja
    expect(leaveDays(_sick, _mon, _sun), 7); // hari kalender
    expect(leaveDays(_late, _mon, _mon), 1); // per jam = satu tanggal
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

  test('leaveWarnings: hanya cek H-3, tanpa cek sisa cuti', () {
    const summary = LeaveSummary(
      year: 2026,
      leaveDaysUsed: 30,
      permitDaysUsed: 0,
      pendingDays: 0,
      byType: [],
      permitsThisMonth: 0,
      minNoticeDays: 3,
    );
    expect(
      leaveWarnings(summary: summary, start: _mon, today: _mon),
      ['Pengajuan kurang dari H-3 sebelum tanggal mulai.'],
    );
    expect(
      leaveWarnings(
        summary: summary,
        start: _mon.add(const Duration(days: 3)),
        today: _mon,
      ),
      isEmpty,
    );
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

extension on LeaveSubmission {
  LeaveSubmission copyStart(DateTime start, DateTime end) => LeaveSubmission(
    leaveType: leaveType,
    startDate: start,
    endDate: end,
    reason: reason,
  );
}
