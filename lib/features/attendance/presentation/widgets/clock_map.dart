import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app/theme.dart';
import '../../../locations/domain/location_entities.dart';

/// Peta OpenStreetMap di layar absen (ATT-02): posisi karyawan, lingkaran
/// radius lokasi kerja, dan garis ke lokasi terdekat.
class ClockMap extends StatelessWidget {
  const ClockMap({
    super.key,
    required this.fix,
    required this.locations,
    required this.nearest,
    required this.showAreas,
  });

  final GpsFix? fix;
  final List<WorkLocation> locations;
  final WorkLocation? nearest;

  /// false pada mode Dinas Luar (tanpa batas radius).
  final bool showAreas;

  /// Titik tengah awal bila GPS belum didapat (sekitar Kebun Kertamanah).
  static const _fallback = LatLng(-6.7712, 107.6105);

  @override
  Widget build(BuildContext context) {
    final me = fix == null ? null : LatLng(fix!.latitude, fix!.longitude);
    final center = me ??
        (nearest != null ? LatLng(nearest!.latitude, nearest!.longitude) : _fallback);

    return FlutterMap(
      // Key berubah saat GPS didapat → peta dibuat ulang di posisi baru.
      key: ValueKey(center),
      options: MapOptions(initialCenter: center, initialZoom: 17.5),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'id.co.ptpn.mestakara.mestakara_hr_mobile',
        ),
        CircleLayer(
          circles: [
            if (showAreas)
              for (final loc in locations)
                CircleMarker(
                  point: LatLng(loc.latitude, loc.longitude),
                  radius: loc.radiusM,
                  useRadiusInMeter: true,
                  color: AppColors.blue.withValues(alpha: 0.15),
                  borderColor: AppColors.blue,
                  borderStrokeWidth: 2,
                ),
            // Lingkar akurasi GPS.
            if (me != null)
              CircleMarker(
                point: me,
                radius: fix!.accuracyM,
                useRadiusInMeter: true,
                color: AppColors.blue.withValues(alpha: 0.18),
              ),
          ],
        ),
        if (showAreas && me != null && nearest != null)
          PolylineLayer(
            polylines: [
              Polyline(
                points: [me, LatLng(nearest!.latitude, nearest!.longitude)],
                color: AppColors.blue,
                strokeWidth: 2,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            if (showAreas)
              for (final loc in locations)
                Marker(
                  point: LatLng(loc.latitude, loc.longitude),
                  width: 40,
                  height: 40,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const Icon(Icons.apartment, color: Colors.white, size: 18),
                  ),
                ),
            if (me != null)
              Marker(
                point: me,
                width: 22,
                height: 22,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.blue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
