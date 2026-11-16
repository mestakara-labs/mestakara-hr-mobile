import 'package:dio/dio.dart';

import '../domain/payroll_entities.dart';
import 'payroll_mapper.dart';

/// Panggilan API upah & slip (PRD 4.11).
///
/// Catatan: slip sengaja TIDAK disimpan di cache HP (data sensitif,
/// keputusan simpan offline masih terbuka di PRD 9.2).
///
/// Boleh melempar exception (DioException, error parsing); semuanya
/// diterjemahkan menjadi Failure oleh [PayrollRepositoryImpl].
class PayrollRemoteDataSource {
  const PayrollRemoteDataSource(this._dio);

  final Dio _dio;

  /// GET /mobile/payslips — daftar slip periode yang sudah dikunci.
  Future<PayslipList> list() async {
    final res = await _dio.get('/mobile/payslips');
    return payslipListFromJson(res.data['data']);
  }

  /// GET /mobile/payslips/{period} — rincian satu periode.
  Future<Payslip> detail(String period) async {
    final res = await _dio.get('/mobile/payslips/$period');
    return payslipFromJson(res.data['data']);
  }
}
