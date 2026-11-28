import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/overtime_entities.dart';
import '../overtime_labels.dart';

/// Tombol geser dua pilihan, mis. "Pengajuan Saya | Usulan Bawahan".
class SegmentToggle extends StatelessWidget {
  const SegmentToggle({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: i == selected ? null : () => onSelected(i),
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected
                        ? AppColors.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    labels[i],
                    style: AppText.custom(
                      14,
                      FontWeight.w700,
                      i == selected ? AppColors.primary : AppColors.textSubtle,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Kotak kecil angka + label di kartu ringkasan.
class OvertimeMiniStat extends StatelessWidget {
  const OvertimeMiniStat(
    this.label,
    this.value, {
    super.key,
    this.color = AppColors.text,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppText.caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        FittedBox(
          child: Text(value, style: AppText.custom(14, FontWeight.w700, color)),
        ),
      ],
    ),
  );
}

/// Kartu satu kiriman lembur.
///
/// [showSubmitter] = tampilkan "Oleh [pengaju]" (tab Usulan Bawahan, atau
/// lembur saya yang diajukan orang lain); selain itu "Untuk: ...".
class OvertimeBatchCard extends StatelessWidget {
  const OvertimeBatchCard({
    super.key,
    required this.batch,
    this.showSubmitter = false,
    this.onTap,
  });

  final OvertimeBatch batch;
  final bool showSubmitter;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final b = batch;
    final (statusText, statusTone) = otStatus(b.status, stage: b.stage);
    final people = b.employeeCount > 1 ? ' · ${b.employeeCount} org' : '';
    final byLabel = b.submittedByLabel;
    final line = showSubmitter || !b.isMine
        ? (byLabel ?? b.sourceLabel)
        : 'Untuk: ${b.forLabel}';

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.orangeSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Text(
                  '${b.date.day}',
                  style: AppText.custom(17, FontWeight.w700, AppColors.orange),
                ),
                Text(
                  Fmt.weekdayShort(b.date).toUpperCase(),
                  style: AppText.custom(9, FontWeight.w600, AppColors.orange),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        b.timeRange,
                        style: AppText.custom(15, FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${b.hoursLabel}$people',
                      style: AppText.custom(13, FontWeight.w700, AppColors.orange),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(b.description, style: AppText.small),
                const SizedBox(height: 4),
                Text(
                  line,
                  style: AppText.custom(11, FontWeight.w500, AppColors.textSubtle),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusPill(b.type, tone: Tone.indigo),
                    if (b.source != 'mobile')
                      StatusPill(b.sourceLabel, tone: Tone.neutral),
                    StatusPill(statusText, tone: statusTone),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Alur persetujuan lembur dari server (atasan pengaju → Superadmin SDM).
class OvertimeFlowCard extends StatelessWidget {
  const OvertimeFlowCard({super.key, required this.steps});

  final List<OvertimeApprovalStep> steps;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Alur Persetujuan', style: AppText.cardTitle),
          for (final s in steps) ...[
            const SizedBox(height: 10),
            FlowStep(
              number: s.step,
              title: s.name,
              subtitle: s.role == 'supervisor'
                  ? [
                      s.label,
                      if (s.positionTitle?.isNotEmpty ?? false) s.positionTitle!,
                    ].join(' · ')
                  : s.label,
              active: s.step == 1,
            ),
          ],
        ],
      ),
    );
  }
}
