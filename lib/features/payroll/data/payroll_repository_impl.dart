import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../domain/payroll_entities.dart';
import '../domain/payroll_repository.dart';
import 'payroll_remote_data_source.dart';

/// Rangkaian dependensi fitur upah & slip (DI lewat Riverpod).
/// Di tes, ganti dengan `payrollRepositoryProvider.overrideWithValue(...)`.
final payrollRemoteDataSourceProvider = Provider(
  (ref) => PayrollRemoteDataSource(ref.watch(dioProvider)),
);

final payrollRepositoryProvider = Provider<PayrollRepository>(
  (ref) => PayrollRepositoryImpl(ref.watch(payrollRemoteDataSourceProvider)),
);

class PayrollRepositoryImpl implements PayrollRepository {
  const PayrollRepositoryImpl(this._remote);

  final PayrollRemoteDataSource _remote;

  @override
  Future<Result<PayslipList>> list() => guard(_remote.list);

  @override
  Future<Result<Payslip>> detail(String period) =>
      guard(() => _remote.detail(period));
}
