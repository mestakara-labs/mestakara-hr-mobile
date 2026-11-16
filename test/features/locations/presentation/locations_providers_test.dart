import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/locations/data/locations_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/locations/domain/location_entities.dart';
import 'package:mestakara_hr_mobile/features/locations/domain/locations_repository.dart';
import 'package:mestakara_hr_mobile/features/locations/presentation/locations_providers.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements LocationsRepository {}

void main() {
  test('gagal memuat → langsung gagal, tanpa retry otomatis (bukan ±38 detik)', () async {
    final repo = _MockRepo();
    when(() => repo.workLocations()).thenAnswer((_) async => const Err(NetworkFailure()));
    // Sengaja TANPA `retry` di container: yang diuji adalah setelan provider.
    final container = ProviderContainer(
      overrides: [locationsRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    final watch = Stopwatch()..start();
    await expectLater(
      container.read(workLocationsProvider.future),
      throwsA(isA<NetworkFailure>()),
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
    verify(() => repo.workLocations()).called(1);
  });

  test('setelah gagal, invalidate mengambil ulang', () async {
    final repo = _MockRepo();
    var fail = true;
    when(() => repo.workLocations()).thenAnswer(
      (_) async => fail
          ? const Err(NetworkFailure())
          : const Ok(<WorkLocation>[]),
    );
    final container = ProviderContainer(
      overrides: [locationsRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    await expectLater(container.read(workLocationsProvider.future), throwsA(anything));
    fail = false;
    container.invalidate(workLocationsProvider);
    expect(await container.read(workLocationsProvider.future), isEmpty);
  });
}
