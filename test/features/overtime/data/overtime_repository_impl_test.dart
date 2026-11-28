import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/overtime/data/overtime_mapper.dart';
import 'package:mestakara_hr_mobile/features/overtime/data/overtime_remote_data_source.dart';
import 'package:mestakara_hr_mobile/features/overtime/data/overtime_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/overtime/domain/overtime_entities.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements OvertimeRemoteDataSource {}

DioException _http(int status, Map<String, dynamic> body) {
  final options = RequestOptions(path: '/mobile/overtimes');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status, data: body),
  );
}

/// Contoh ITEM dari kontrak api-0c (kiriman 2 orang, satu disesuaikan).
final _batchJson = <String, dynamic>{
  'batch_id': 'b-1',
  'date': '2026-11-02',
  'start_time': '17:00',
  'end_time': '19:00',
  'hours': 2,
  'description': 'Petik blok 12',
  'type': 'Reguler',
  'source': 'mobile',
  'status': 'partial',
  'stage': null,
  'submitted_at': '2026-11-02T20:00:00+07:00',
  'submitted_by': {'employee_id': 'e1', 'name': 'Dewi Lestari', 'position_title': 'Mandor Regu Petik'},
  'is_mine': true,
  'includes_self': true,
  'employee_count': 2,
  'for_label': 'Saya + Rina Marlina',
  'supervisor': {'name': 'Budi Santoso', 'decision': 'approve', 'decided_at': '2026-11-02T21:00:00+07:00'},
  'employees': [
    {
      'request_id': 'r1', 'number': 'LBR/1', 'employee_id': 'e1', 'name': 'Dewi Lestari', 'initials': 'DL',
      'position_title': 'Mandor Regu Petik', 'is_self': true, 'status': 'approved', 'stage': 'approved',
      'start_time': '17:00', 'end_time': '19:00', 'hours': 2,
      'approved_start_time': '17:00', 'approved_end_time': '18:00', 'approved_minutes': 60, 'approved_hours': 1,
      'approved_description': 'Petik blok 12 (hujan)', 'is_adjusted': true, 'adjustment_reason': 'Absen pulang 18.10',
      'reject_reason': null, 'note_for_employee': 'Dihitung sampai 18.00', 'decided_at': null,
    },
    {
      'request_id': 'r2', 'number': 'LBR/2', 'employee_id': 'e2', 'name': 'Rina Marlina', 'initials': 'RM',
      'position_title': 'Pemetik Teh', 'is_self': false, 'status': 'rejected', 'stage': 'rejected',
      'start_time': '17:00', 'end_time': '19:00', 'hours': 2,
      'approved_start_time': null, 'approved_end_time': null, 'approved_minutes': null, 'approved_hours': null,
      'approved_description': null, 'is_adjusted': false, 'adjustment_reason': null,
      'reject_reason': 'Tidak absen pulang', 'note_for_employee': null, 'decided_at': null,
    },
  ],
};

final _submission = OvertimeSubmission(
  employeeIds: const ['e1', 'e2'],
  date: DateTime(2026, 11, 2),
  startTime: '17:00',
  endTime: '19:00',
  description: 'Petik blok 12',
);

void main() {
  late _MockRemote remote;
  late OvertimeRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(_submission);
  });

  setUp(() {
    remote = _MockRemote();
    repo = OvertimeRepositoryImpl(remote);
  });

  test('mapper membaca ITEM kiriman: jam disetujui, penyesuaian, catatan', () {
    final b = overtimeBatchFromJson(_batchJson);
    expect(b.batchId, 'b-1');
    expect(b.status, 'partial');
    expect(b.forLabel, 'Saya + Rina Marlina');
    expect(b.submittedBy?.positionTitle, 'Mandor Regu Petik');
    expect(b.supervisor?.decision, 'approve');
    final me = b.myRow!;
    expect(me.approvedEndTime, '18:00');
    expect(me.approvedHours, 1);
    expect(me.isAdjusted, isTrue);
    expect(me.noteForEmployee, 'Dihitung sampai 18.00');
    expect(b.employees[1].rejectReason, 'Tidak absen pulang');
  });

  test('mapper candidates membaca alur & konflik', () {
    final c = overtimeCandidatesFromJson({
      'date': '2026-11-02',
      'approval_flow': [
        {'step': 1, 'role': 'supervisor', 'label': 'Atasan', 'name': 'Budi Santoso', 'position_title': 'Mandor Kebun'},
        {'step': 2, 'role': 'superadmin', 'label': 'Persetujuan akhir', 'name': 'Superadmin SDM'},
      ],
      'items': [
        {'employee_id': 'e1', 'name': 'Dewi', 'initials': 'DL', 'is_self': true, 'brm_level': 5, 'conflict': null},
        {
          'employee_id': 'e2', 'name': 'Rina', 'initials': 'RM', 'is_self': false,
          'conflict': {'employee_id': 'e2', 'employee_name': 'Rina', 'reason': 'already_submitted', 'message': 'Sudah.', 'batch_id': 'b-9'},
        },
      ],
    });
    expect(c.approvalFlow.map((s) => s.name), ['Budi Santoso', 'Superadmin SDM']);
    expect(c.items.first.conflict, isNull);
    expect(c.items.last.conflict?.isAlreadySubmitted, isTrue);
    expect(c.items.last.conflict?.batchId, 'b-9');
  });

  test('submission dikirim dengan employee_ids', () {
    final f = overtimeSubmissionToFields(_submission);
    expect(f['employee_ids'], ['e1', 'e2']);
    expect(f['date'], '2026-11-02');
  });

  test('kirim berhasil -> OvertimeSubmitted', () async {
    when(() => remote.create(any())).thenAnswer((_) async => overtimeBatchFromJson(_batchJson));
    final r = await repo.create(_submission);
    expect(r.valueOrNull, isA<OvertimeSubmitted>());
  });

  test('422 overtime_conflict -> OvertimeConflicted (bukan kegagalan)', () async {
    when(() => remote.create(any())).thenThrow(
      _http(422, {
        'message': 'Lembur Rina Marlina ... telah diajukan oleh Budi Santoso (Mandor Kebun).',
        'code': 'overtime_conflict',
        'data': {
          'conflicts': [
            {
              'employee_id': 'e2', 'employee_name': 'Rina Marlina', 'reason': 'already_submitted',
              'message': 'Lembur Rina Marlina ... telah diajukan oleh Budi Santoso (Mandor Kebun).',
              'batch_id': 'b-9', 'date': '2026-11-02', 'start_time': '17:00', 'end_time': '19:00',
              'submitted_by': {'employee_id': 'e0', 'name': 'Budi Santoso', 'position_title': 'Mandor Kebun'},
              'status': 'pending', 'stage': 'pending_supervisor',
            },
          ],
        },
      }),
    );
    final r = await repo.create(_submission);
    final outcome = r.valueOrNull as OvertimeConflicted;
    expect(outcome.conflicts.single.employeeName, 'Rina Marlina');
    expect(outcome.conflicts.single.submittedBy?.name, 'Budi Santoso');
  });

  test('422 lain -> ServerFailure dengan pesan backend', () async {
    when(() => remote.create(any())).thenThrow(
      _http(422, {'message': 'Lembur dicatat paling lambat H+3.', 'code': 'too_late'}),
    );
    final r = await repo.create(_submission);
    final failure = (r as Err).failure;
    expect(failure, isA<ServerFailure>());
    expect(failure.message, 'Lembur dicatat paling lambat H+3.');
  });

  test('tanpa koneksi -> NetworkFailure', () async {
    when(() => remote.month(any())).thenThrow(
      DioException(requestOptions: RequestOptions(path: '/'), type: DioExceptionType.connectionError),
    );
    final r = await repo.month(DateTime(2026, 11));
    expect((r as Err).failure, isA<NetworkFailure>());
  });

  test('data rusak -> UnexpectedFailure', () async {
    when(() => remote.month(any())).thenThrow(TypeError());
    final r = await repo.month(DateTime(2026, 11));
    expect((r as Err).failure, isA<UnexpectedFailure>());
  });
}
