import '../../../core/domain/result.dart';
import 'payroll_entities.dart';

/// Kontrak data upah & slip. Implementasi: data/payroll_repository_impl.dart.
///
/// Semua method mengembalikan [Result]; tidak ada exception yang keluar.
abstract interface class PayrollRepository {
  /// GET /mobile/payslips — daftar slip periode yang sudah dikunci.
  Future<Result<PayslipList>> list();

  /// GET /mobile/payslips/{period} — rincian satu periode.
  Future<Result<Payslip>> detail(String period);
}
