import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'payroll_models.dart';

/// Panggilan API upah & slip (PRD 4.11).
///
/// Catatan: slip sengaja TIDAK disimpan di cache HP (data sensitif,
/// keputusan simpan offline masih terbuka di PRD 9.2).
class PayrollApi {
  /// GET /mobile/payslips — daftar slip periode yang sudah dikunci.
  static Future<PayslipList> list() async {
    final res = await Api.dio.get('/mobile/payslips');
    return PayslipList.fromJson(res.data['data']);
  }

  /// GET /mobile/payslips/{period} — rincian satu periode.
  static Future<Payslip> detail(String period) async {
    final res = await Api.dio.get('/mobile/payslips/$period');
    return Payslip.fromJson(res.data['data']);
  }
}

final payslipsProvider = FutureProvider.autoDispose<PayslipList>(
  (ref) => PayrollApi.list(),
);

final payslipDetailProvider = FutureProvider.autoDispose.family<Payslip, String>(
  (ref, period) => PayrollApi.detail(period),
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
