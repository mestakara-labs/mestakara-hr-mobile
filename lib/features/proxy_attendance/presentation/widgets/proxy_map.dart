import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app/theme.dart';
import '../../../locations/domain/location_entities.dart';

/// Peta OpenStreetMap berisi posisi GPS atasan (tanpa lingkaran area,
/// karena absen oleh atasan tidak dicek area — PROXY-06).
class ProxyMap extends StatelessWidget {
  const ProxyMap({super.key, required this.fix});

  /// Posisi atasan. null = GPS belum didapat.
  final GpsFix? fix;

  /// Titik tengah awal sebelum GPS didapat (Kebun Kertamanah).
  static const _fallback = LatLng(-6.7712, 107.6103);

  @override
  Widget build(BuildContext context) {
    final point = fix == null ? _fallback : LatLng(fix!.latitude, fix!.longitude);
    return FlutterMap(
      // Key berubah saat posisi didapat → peta pindah ke posisi baru.
      key: ValueKey(point),
      options: MapOptions(initialCenter: point, initialZoom: 17),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'id.co.ptpn.mestakara.mestakara_hr_mobile',
        ),
        if (fix != null) ...[
          CircleLayer(
            circles: [
              CircleMarker(
                point: point,
                radius: fix!.accuracyM,
                useRadiusInMeter: true,
                color: AppColors.blue.withValues(alpha: 0.15),
              ),
            ],
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: point,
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
      ],
    );
  }
}
