import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/locations/domain/location_entities.dart';
import 'package:mestakara_hr_mobile/features/locations/domain/usecases/check_area.dart';

// Kebun Blok A (radius 100 m). 0.001° lintang ≈ 111 m.
const _blokA = WorkLocation(
  id: '1',
  name: 'Kebun Blok A',
  latitude: -6.77100,
  longitude: 107.61072,
  radiusM: 100,
);
const _jauh = WorkLocation(
  id: '2',
  name: 'Kantor Pusat',
  latitude: -6.90000,
  longitude: 107.60000,
  radiusM: 100,
);

GpsFix _fix(double lat, {double accuracy = 5}) => GpsFix(
  latitude: lat,
  longitude: 107.61072,
  accuracyM: accuracy,
  isMocked: false,
);

void main() {
  test('di dalam radius -> inside, lokasi terdekat terpilih', () {
    final r = checkArea(_fix(-6.77130), [_jauh, _blokA]); // ±33 m
    expect(r.inside, isTrue);
    expect(r.nearest?.name, 'Kebun Blok A');
    expect(r.distanceM, closeTo(33, 2));
  });

  test('di luar radius dengan akurasi baik -> tidak inside', () {
    final r = checkArea(_fix(-6.77220), [_blokA]); // ±133 m
    expect(r.inside, isFalse);
  });

  test('aturan longgar: jarak dikurangi akurasi GPS', () {
    // ±133 m, akurasi 40 m → 93 m ≤ 100 m → valid (PRD 5).
    final r = checkArea(_fix(-6.77220, accuracy: 40), [_blokA]);
    expect(r.inside, isTrue);
  });

  test('tanpa lokasi kerja -> nearest null, tidak inside', () {
    final r = checkArea(_fix(-6.77100), const []);
    expect(r.nearest, isNull);
    expect(r.inside, isFalse);
    expect(r.distanceM, double.infinity);
  });
}
