import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/result.dart';
import '../data/overtime_repository_impl.dart';
import '../domain/overtime_entities.dart';
import '../domain/usecases/record_overtime.dart';

/// State layar lembur. Kegagalan muncul sebagai AsyncValue.error
/// berisi Failure (ditampilkan oleh AsyncView).

/// Lembur saya per bulan. Kunci: tanggal 1 bulan yang dipilih.
final overtimeMonthProvider = FutureProvider.autoDispose
    .family<OvertimeMonth, DateTime>(
      (ref, month) async =>
          (await ref.watch(overtimeRepositoryProvider).month(month))
              .valueOrThrow,
    );

/// Usulan lembur bawahan langsung per bulan.
final subordinateProposalsProvider = FutureProvider.autoDispose
    .family<SubordinateProposals, DateTime>(
      (ref, month) async => (await ref
              .watch(overtimeRepositoryProvider)
              .subordinateProposals(month))
          .valueOrThrow,
    );

/// Satu kiriman lembur (layar detail).
final overtimeBatchProvider = FutureProvider.autoDispose
    .family<OvertimeBatch, String>(
      (ref, batchId) async =>
          (await ref.watch(overtimeRepositoryProvider).batch(batchId))
              .valueOrThrow,
    );

/// Kunci [overtimeCandidatesProvider]: tanggal + jam (jam opsional; bila
/// diisi server sekalian memeriksa bentrok).
typedef OvertimeCandidatesQuery = ({
  DateTime date,
  String? startTime,
  String? endTime,
});

/// Calon karyawan + alur persetujuan untuk form "Ajukan Lembur".
final overtimeCandidatesProvider = FutureProvider.autoDispose
    .family<OvertimeCandidates, OvertimeCandidatesQuery>(
      (ref, q) async => (await ref
              .watch(overtimeRepositoryProvider)
              .candidates(q.date, startTime: q.startTime, endTime: q.endTime))
          .valueOrThrow,
    );

/// Aksi lembur. Setelah terkirim, daftar dimuat ulang otomatis.
final overtimeActionsProvider = Provider(OvertimeActions.new);

class OvertimeActions {
  OvertimeActions(this._ref);

  final Ref _ref;

  /// Validasi lalu kirim (lihat [RecordOvertime]). Bentrok dikembalikan
  /// sebagai [OvertimeConflicted].
  Future<Result<OvertimeSubmitOutcome>> submit(
    OvertimeSubmission submission,
  ) async {
    final useCase = RecordOvertime(_ref.read(overtimeRepositoryProvider));
    final result = await useCase(submission);
    // Semua bulan dimuat ulang: tanggal lembur bisa jatuh di bulan
    // yang berbeda dari bulan yang sedang ditampilkan.
    if (result case Ok(value: OvertimeSubmitted())) {
      _ref.invalidate(overtimeMonthProvider);
      _ref.invalidate(subordinateProposalsProvider);
    }
    return result;
  }
}
