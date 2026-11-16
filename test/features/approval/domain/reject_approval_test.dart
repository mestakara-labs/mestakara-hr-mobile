import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/approval/domain/approval_repository.dart';
import 'package:mestakara_hr_mobile/features/approval/domain/usecases/reject_approval.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements ApprovalRepository {}

void main() {
  late _MockRepo repo;
  late RejectApproval reject;

  setUp(() {
    repo = _MockRepo();
    reject = RejectApproval(repo);
  });

  test('alasan kosong -> ValidationFailure, tidak dikirim', () async {
    final r = await reject('A1', reason: '   ');

    final failure = (r as Err).failure;
    expect(failure, isA<ValidationFailure>());
    expect(failure.message, 'Alasan penolakan wajib diisi.');
    verifyNever(
      () => repo.reject(
        any(),
        reason: any(named: 'reason'),
        note: any(named: 'note'),
      ),
    );
  });

  test('alasan terisi -> diteruskan ke repository', () async {
    when(
      () =>
          repo.reject('A1', reason: 'Bentrok jadwal tim', note: 'Ajukan ulang'),
    ).thenAnswer((_) async => const Ok(null));

    final r = await reject(
      'A1',
      reason: 'Bentrok jadwal tim',
      note: 'Ajukan ulang',
    );

    expect(r, isA<Ok<void>>());
  });

  test('kegagalan repository diteruskan apa adanya', () async {
    when(
      () => repo.reject(
        any(),
        reason: any(named: 'reason'),
        note: any(named: 'note'),
      ),
    ).thenAnswer(
      (_) async => const Err(ServerFailure('Pengajuan sudah diputuskan.')),
    );

    final r = await reject('A1', reason: 'Dokumen kurang');

    expect((r as Err).failure.message, 'Pengajuan sudah diputuskan.');
  });
}
