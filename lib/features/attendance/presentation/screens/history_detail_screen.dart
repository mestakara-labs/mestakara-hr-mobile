import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../attendance_providers.dart';
import '../../domain/attendance_entities.dart';
import '../widgets/history_widgets.dart';

/// Layar "Detail Absen" satu hari (desain "Riwayat / Detail Absen").
class HistoryDetailScreen extends ConsumerWidget {
  const HistoryDetailScreen({super.key, required this.date});

  /// Tanggal "2026-10-28".
  final String date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(historyDetailProvider(date));
    return SubPage(
      title: 'Detail Absen',
      body: AsyncView(
        value: detail,
        onRetry: () => ref.invalidate(historyDetailProvider(date)),
        builder: (d) => _content(d),
      ),
    );
  }

  Widget _content(HistoryDetail d) {
    final day = d.day;
    final hours = d.workMinutes ~/ 60;
    final minutes = d.workMinutes % 60;
    final flagged = day.flags.contains('outside_area') || day.flags.contains('offline');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(Fmt.dayDate(day.date), style: AppText.custom(18, FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  StatusPill('${day.code} · ${day.codeLabel}', tone: toneForCode(day.code)),
                  for (final f in day.flags) flagPill(f),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.schedule, size: 16, color: AppColors.textSubtle),
                  const SizedBox(width: 6),
                  Text(d.shiftLabel, style: AppText.small),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: StatTile(value: '${hours}j ${minutes}m', label: 'Durasi kerja')),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                value: '${day.lateMinutes} mnt',
                label: 'Terlambat',
                color: day.lateMinutes > 0 ? AppColors.orange : AppColors.primary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                value: '${d.earlyLeaveMinutes} mnt',
                label: 'Pulang cepat',
                color: d.earlyLeaveMinutes > 0 ? AppColors.orange : AppColors.primary,
              ),
            ),
          ],
        ),
        const SectionHeader('Rekam Absen'),
        if (d.events.isEmpty) EmptyView(day.note ?? 'Tidak ada rekam absen pada hari ini.'),
        for (final e in d.events) ...[_eventCard(e), const SizedBox(height: 10)],
        const SizedBox(height: 4),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InfoRow(
                'Status kirim',
                d.events.isEmpty ? '-' : '✓ Terkirim (${d.events.length} absen)',
                valueColor: AppColors.primary,
              ),
              InfoRow('Dicatat oleh', d.recordedBy),
              if (flagged || day.note != null) ...[
                const SizedBox(height: 6),
                Text('Catatan', style: AppText.custom(13, FontWeight.w400, AppColors.textSubtle)),
                const SizedBox(height: 4),
                Text(
                  day.note ?? 'Absen bertanda (luar area, offline) ditinjau Superadmin.',
                  style: AppText.custom(13, FontWeight.w500),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _eventCard(HistoryEvent e) {
    final where = e.isValid
        ? '${e.locationName} · dalam area · ±${e.accuracyM ?? '-'} m'
        : '${e.locationName} · ${e.distanceM ?? '-'} m · ±${e.accuracyM ?? '-'} m';
    final timeSource = e.isOffline
        ? 'Offline · jam HP${e.receivedAt == null ? '' : ' · diterima ${Fmt.time(e.receivedAt)}'}'
        : 'Online · waktu server ${Fmt.timeWithSeconds(e.occurredAt)}';
    final (pill, tone) = !e.isValid
        ? ('Luar area', Tone.orange)
        : e.isOffline
            ? ('Offline', Tone.blue)
            : e.bySupervisor
                ? ('Oleh atasan', Tone.indigo)
                : ('Dalam area', Tone.green);

    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              IconTile(icon: e.isClockIn ? Icons.login : Icons.logout, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.isClockIn ? 'Absen Masuk' : 'Absen Pulang', style: AppText.custom(14, FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(where, style: AppText.small),
                    Text(timeSource, style: AppText.caption),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(Fmt.time(e.occurredAt), style: AppText.custom(18, FontWeight.w700)),
                  const SizedBox(height: 4),
                  StatusPill(pill, tone: tone),
                ],
              ),
            ],
          ),
          // Peta kecil untuk absen di luar area: posisi vs lingkaran lokasi kerja.
          if (!e.isValid && e.latitude != null && e.areaLatitude != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(height: 120, child: _miniMap(e)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _miniMap(HistoryEvent e) {
    final me = LatLng(e.latitude!, e.longitude!);
    final area = LatLng(e.areaLatitude!, e.areaLongitude!);
    return FlutterMap(
      options: MapOptions(
        initialCameraFit: CameraFit.coordinates(coordinates: [me, area], padding: const EdgeInsets.all(30)),
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'id.co.ptpn.mestakara.mestakara_hr_mobile',
        ),
        CircleLayer(
          circles: [
            CircleMarker(
              point: area,
              radius: e.areaRadiusM ?? 50,
              useRadiusInMeter: true,
              color: AppColors.blue.withValues(alpha: 0.15),
              borderColor: AppColors.blue,
              borderStrokeWidth: 1.5,
            ),
          ],
        ),
        MarkerLayer(
          markers: [
            Marker(point: area, width: 10, height: 10, child: _dot(AppColors.primary)),
            Marker(point: me, width: 14, height: 14, child: _dot(AppColors.orange)),
          ],
        ),
      ],
    );
  }

  Widget _dot(Color color) => Container(
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 2),
    ),
  );
}
