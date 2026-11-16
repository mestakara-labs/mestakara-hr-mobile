import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/approval/data/approval_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/approval/domain/approval_entities.dart';
import 'package:mestakara_hr_mobile/features/approval/domain/approval_repository.dart';
import 'package:mestakara_hr_mobile/features/approval/presentation/approval_providers.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements ApprovalRepository {}

const _list = ApprovalList(
  summary: ApprovalSummary(
    pending: 0,
    pendingLeave: 0,
    pendingPermit: 0,
    approvedThisMonth: 0,
    rejectedThisMonth: 0,
    teamOnLeaveToday: 0,
  ),
  items: [],
);

void main() {
  late _MockRepo repo;
  late ProviderContainer container;

  setUp(() {
    repo = _MockRepo();
    container = ProviderContainer(
      overrides: [approvalRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    when(() => repo.list(any())).thenAnswer((_) async => const Ok(_list));
  });

  Future<void> listen() async {
    container.listen(approvalsProvider('pending'), (_, _) {});
    await container.read(approvalsProvider('pending').future);
  }

  test('reject berhasil -> daftar dimuat ulang', () async {
    when(() => repo.reject('A1', reason: 'Dokumen kurang', note: null))
        .thenAnswer((_) async => const Ok(null));
    await listen();

    final r = await container
        .read(approvalActionsProvider)
        .reject('A1', reason: 'Dokumen kurang');
    await container.read(approvalsProvider('pending').future);

    expect(r, isA<Ok<void>>());
    verify(() => repo.list('pending')).called(2);
  });

  test(
    'reject tanpa alasan -> ValidationFailure, daftar tidak dimuat ulang',
    () async {
      await listen();

      final r = await container
          .read(approvalActionsProvider)
          .reject('A1', reason: '');

      expect((r as Err).failure, isA<ValidationFailure>());
      verify(() => repo.list('pending')).called(1);
    },
  );
}
