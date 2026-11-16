import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/locations_repository_impl.dart';
import '../domain/location_entities.dart';

/// Lokasi kerja karyawan. Sengaja tidak autoDispose: dipakai berulang di
/// layar absen dan jarang berubah selama aplikasi terbuka.
final workLocationsProvider = FutureProvider<List<WorkLocation>>(
  (ref) async =>
      (await ref.watch(locationsRepositoryProvider).workLocations()).valueOrThrow,
);
