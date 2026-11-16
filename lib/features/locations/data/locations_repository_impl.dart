import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client.dart';
import '../../../core/data/guard.dart';
import '../../../core/domain/result.dart';
import '../domain/location_entities.dart';
import '../domain/locations_repository.dart';
import 'locations_remote_data_source.dart';

final locationsRemoteDataSourceProvider = Provider(
  (ref) => LocationsRemoteDataSource(ref.watch(dioProvider)),
);

final locationsRepositoryProvider = Provider<LocationsRepository>(
  (ref) => LocationsRepositoryImpl(ref.watch(locationsRemoteDataSourceProvider)),
);

class LocationsRepositoryImpl implements LocationsRepository {
  const LocationsRepositoryImpl(this._remote);

  final LocationsRemoteDataSource _remote;

  @override
  Future<Result<List<WorkLocation>>> workLocations() =>
      guard(_remote.workLocations);
}
