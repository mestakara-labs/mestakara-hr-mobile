import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/result.dart';
import '../data/approval_repository_impl.dart';
import '../domain/approval_entities.dart';
import '../domain/usecases/reject_approval.dart';

/// State layar persetujuan. Kegagalan muncul sebagai AsyncValue.error
/// berisi Failure (ditampilkan oleh AsyncView).

/// Daftar pengajuan per filter status.
final approvalsProvider = FutureProvider.autoDispose
    .family<ApprovalList, String>(
      (ref, status) async =>
          (await ref.watch(approvalRepositoryProvider).list(status))
              .valueOrThrow,
    );

/// Detail satu pengajuan.
final approvalDetailProvider = FutureProvider.autoDispose
    .family<ApprovalItem, String>(
      (ref, id) async =>
          (await ref.watch(approvalRepositoryProvider).detail(id)).valueOrThrow,
    );

/// Aksi persetujuan. Setelah berhasil, daftar & detail dimuat ulang otomatis.
final approvalActionsProvider = Provider(ApprovalActions.new);

class ApprovalActions {
  ApprovalActions(this._ref);

  final Ref _ref;

  /// Setujui pengajuan; [note] catatan opsional untuk karyawan.
  Future<Result<void>> approve(String id, {String? note}) async {
    final result = await _ref
        .read(approvalRepositoryProvider)
        .approve(id, note: note);
    if (result is Ok) _reload(id);
    return result;
  }

  /// Tolak pengajuan; alasan wajib (lihat [RejectApproval]).
  Future<Result<void>> reject(
    String id, {
    required String reason,
    String? note,
  }) async {
    final useCase = RejectApproval(_ref.read(approvalRepositoryProvider));
    final result = await useCase(id, reason: reason, note: note);
    if (result is Ok) _reload(id);
    return result;
  }

  /// Setujui semua karyawan satu kiriman lembur sekaligus.
  Future<Result<BulkDecisionResult>> approveAll(List<String> ids) async {
    final result = await _ref.read(approvalRepositoryProvider).approveAll(ids);
    if (result is Ok) {
      _ref.invalidate(approvalsProvider);
      for (final id in ids) {
        _ref.invalidate(approvalDetailProvider(id));
      }
    }
    return result;
  }

  void _reload(String id) {
    _ref.invalidate(approvalsProvider);
    _ref.invalidate(approvalDetailProvider(id));
  }
}
