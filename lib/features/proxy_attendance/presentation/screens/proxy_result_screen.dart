import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/proxy_attendance_entities.dart';
import '../proxy_attendance_labels.dart';

/// Layar "Absenkan Bawahan / Hasil per Bawahan" (PROXY-10).
class ProxyResultScreen extends StatelessWidget {
  const ProxyResultScreen({super.key, required this.outcome});

  final ProxyOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final typeLabel = outcome.eventType.label;
    final accepted = outcome.count(ProxyItemStatus.accepted);
    final rejected = outcome.count(ProxyItemStatus.rejected);
    final waiting = outcome.count(ProxyItemStatus.waiting);

    final headline = [
      if (accepted > 0) '$accepted berhasil',
      if (waiting > 0) '$waiting menunggu',
      if (rejected > 0) '$rejected ditolak',
    ].join(' · ');

    return SubPage(
      title: 'Hasil Absen Bawahan',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Yang ditolak tidak dicatat. Absen terlewat dikoreksi Superadmin.', style: AppText.small),
          const SizedBox(height: 10),
          AppButton(label: 'Selesai', onPressed: () => context.go('/home')),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Absen $typeLabel · ${Fmt.time(outcome.time)} WIB', style: AppText.small),
                const SizedBox(height: 6),
                Text(headline, style: AppText.display(26)),
                const SizedBox(height: 6),
                Text(
                  'Dicatat oleh Anda (atasan) · GPS Anda ±${outcome.accuracyM.round()} m · '
                  '${waiting > 0 ? 'sebagian menunggu sinyal' : 'terkirim'}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const SectionHeader('Hasil per bawahan'),
          for (final item in outcome.items) ...[
            _ResultTile(item: item, typeLabel: typeLabel, time: outcome.time),
            const SizedBox(height: 10),
          ],
          if (rejected > 0) ...[
            const SizedBox(height: 8),
            AppCard(
              color: AppColors.surfaceSunken,
              borderColor: AppColors.surfaceSunken,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Kemungkinan alasan ditolak server', style: AppText.bodyStrong),
                  const SizedBox(height: 8),
                  for (final reason in const [
                    'Sudah diabsenkan (satu masuk & satu pulang per hari)',
                    'Di luar jendela absen shift',
                    'Bukan bawahan Anda pada tanggal absen',
                    'Status bawahan bukan lagi Casual',
                    'Periode payroll sudah dikunci',
                  ])
                    Text('• $reason', style: AppText.small),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.item, required this.typeLabel, required this.time});

  final ProxyResultItem item;
  final String typeLabel;
  final DateTime time;

  @override
  Widget build(BuildContext context) {
    final (tone, badge, detail) = switch (item.status) {
      ProxyItemStatus.accepted => (Tone.green, 'Berhasil', '$typeLabel ${Fmt.time(time)} · terkirim · oleh atasan'),
      ProxyItemStatus.waiting => (Tone.orange, 'Menunggu', '$typeLabel ${Fmt.time(time)} · tersimpan di HP · menunggu sinyal'),
      ProxyItemStatus.rejected => (Tone.red, 'Ditolak', 'Ditolak: ${item.message ?? '-'}'),
    };
    final isRejected = item.status == ProxyItemStatus.rejected;

    return AppCard(
      color: isRejected ? const Color(0xFFFFF7F7) : AppColors.surface,
      borderColor: isRejected ? const Color(0xFFF6D3D3) : AppColors.border,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          InitialsAvatar(item.subordinate.initials, tone: isRejected ? Tone.red : Tone.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.subordinate.name, style: AppText.custom(15, FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: AppText.custom(12, FontWeight.w400, isRejected ? AppColors.red : AppColors.textSubtle),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusPill(badge, tone: tone),
        ],
      ),
    );
  }
}
