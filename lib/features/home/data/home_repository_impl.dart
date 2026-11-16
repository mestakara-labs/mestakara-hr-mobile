import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../domain/home_entities.dart';
import '../domain/home_repository.dart';
import 'home_remote_data_source.dart';

/// Rangkaian dependensi beranda (DI lewat Riverpod).
/// Di tes, ganti dengan `homeRepositoryProvider.overrideWithValue(...)`.
final homeRemoteDataSourceProvider = Provider(
  (ref) => HomeRemoteDataSource(ref.watch(dioProvider)),
);

final homeRepositoryProvider = Provider<HomeRepository>(
  (ref) => HomeRepositoryImpl(ref.watch(homeRemoteDataSourceProvider)),
);

class HomeRepositoryImpl implements HomeRepository {
  const HomeRepositoryImpl(this._remote);

  final HomeRemoteDataSource _remote;

  @override
  Future<Result<TodayInfo>> today() => guard(_remote.today);

  @override
  Future<Result<List<WeekDay>>> week(DateTime monday, DateTime sunday) =>
      guard(() => _remote.week(monday, sunday));

  @override
  Future<Result<SubordinateCounts>> subordinateCounts() => guard(_remote.subordinateCounts);
}
