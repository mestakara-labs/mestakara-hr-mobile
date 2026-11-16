import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/result.dart';
import '../data/overtime_repository_impl.dart';
import '../domain/overtime_entities.dart';
import '../domain/usecases/record_overtime.dart';

/// State layar lembur. Kegagalan muncul sebagai AsyncValue.error
/// berisi Failure (ditampilkan oleh AsyncView).

/// Rekap lembur per bulan. Kunci: tanggal 1 bulan yang dipilih.
final overtimeMonthProvider = FutureProvider.autoDispose
    .family<OvertimeMonth, DateTime>(
      (ref, month) async =>
          (await ref.watch(overtimeRepositoryProvider).month(month))
              .valueOrThrow,
    );

/// Aksi lembur. Setelah berhasil, rekap dimuat ulang otomatis.
final overtimeActionsProvider = Provider(OvertimeActions.new);

class OvertimeActions {
  OvertimeActions(this._ref);

  final Ref _ref;

  /// Validasi lalu kirim (lihat [RecordOvertime]).
  Future<Result<void>> record(OvertimeSubmission submission) async {
    final useCase = RecordOvertime(_ref.read(overtimeRepositoryProvider));
    final result = await useCase(submission);
    // Semua bulan dimuat ulang: tanggal lembur bisa jatuh di bulan
    // yang berbeda dari bulan yang sedang ditampilkan.
    if (result is Ok) _ref.invalidate(overtimeMonthProvider);
    return result;
  }
}
