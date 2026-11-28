import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/result.dart';
import '../data/leave_repository_impl.dart';
import '../domain/leave_entities.dart';
import '../domain/usecases/submit_leave_request.dart';

/// State layar izin. Kegagalan muncul sebagai AsyncValue.error
/// berisi Failure (ditampilkan oleh AsyncView).

final leaveSummaryProvider = FutureProvider.autoDispose(
  (ref) async => (await ref.watch(leaveRepositoryProvider).summary()).valueOrThrow,
);

/// Jenis izin & cuti aktif dari server (form izin memakai grup 'permit').
final leaveTypesProvider = FutureProvider.autoDispose(
  (ref) async => (await ref.watch(leaveRepositoryProvider).types()).valueOrThrow,
);

final leaveRequestsProvider = FutureProvider.autoDispose(
  (ref) async => (await ref.watch(leaveRepositoryProvider).requests()).valueOrThrow,
);

/// Aksi izin. Setelah berhasil, data layar dimuat ulang otomatis.
final leaveActionsProvider = Provider(LeaveActions.new);

class LeaveActions {
  LeaveActions(this._ref);

  final Ref _ref;

  /// Validasi lalu kirim (lihat [SubmitLeaveRequest]).
  Future<Result<void>> submit(LeaveSubmission submission) async {
    final useCase = SubmitLeaveRequest(_ref.read(leaveRepositoryProvider));
    final result = await useCase(submission);
    if (result is Ok) _reload();
    return result;
  }

  /// Batalkan pengajuan yang masih menunggu (LEAVE-06).
  Future<Result<void>> cancel(String id) async {
    final result = await _ref.read(leaveRepositoryProvider).cancel(id);
    if (result is Ok) _reload();
    return result;
  }

  void _reload() {
    _ref.invalidate(leaveSummaryProvider);
    _ref.invalidate(leaveRequestsProvider);
  }
}
