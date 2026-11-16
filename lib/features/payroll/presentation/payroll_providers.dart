import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/payroll_repository_impl.dart';
import '../domain/payroll_entities.dart';

/// State layar upah & slip. Kegagalan muncul sebagai AsyncValue.error
/// berisi Failure (ditampilkan oleh AsyncView).

final payslipsProvider = FutureProvider.autoDispose<PayslipList>(
  (ref) async => (await ref.watch(payrollRepositoryProvider).list()).valueOrThrow,
);

final payslipDetailProvider = FutureProvider.autoDispose.family<Payslip, String>(
  (ref, period) async =>
      (await ref.watch(payrollRepositoryProvider).detail(period)).valueOrThrow,
);

/// Sembunyikan / tampilkan nominal upah (tombol mata, PAY-06).
/// Bawaan: tersembunyi = false.
class HideAmountController extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final hideAmountProvider = NotifierProvider<HideAmountController, bool>(
  HideAmountController.new,
);
