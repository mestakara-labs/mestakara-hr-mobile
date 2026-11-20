import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/locations/data/locations_mapper.dart';

void main() {
  test('id UUID dari server dibaca sebagai string', () {
    final l = workLocationFromJson({
      'id': '9b1d3c2e-7f00-4a6e-9f1a-0c2b3d4e5f60',
      'name': 'Blok Teh 12',
      'latitude': -6.77125,
      'longitude': 107.61072,
      'radius_m': 100,
    });
    expect(l.id, '9b1d3c2e-7f00-4a6e-9f1a-0c2b3d4e5f60');
    expect(l.radiusM, 100.0);
  });

  test('koordinat berupa string desimal tetap terbaca', () {
    final l = workLocationFromJson({
      'id': 5,
      'name': 'Blok A',
      'latitude': '-6.7712500',
      'longitude': '107.6107200',
      'radius_m': '80',
    });
    expect(l.id, '5');
    expect(l.latitude, closeTo(-6.77125, 1e-9));
    expect(l.radiusM, 80.0);
  });
}
