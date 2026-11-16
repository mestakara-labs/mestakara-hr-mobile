import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/organization_entities.dart';
import '../organization_labels.dart';
import '../organization_providers.dart';

/// Riwayat Jabatan, hanya baca (desain: "Tahap Berikutnya / Riwayat Jabatan",
/// ORG-02). Isi: ringkasan (masa kerja, jumlah jabatan, status) → garis
/// waktu penugasan, terbaru di atas.
class AssignmentHistoryScreen extends ConsumerWidget {
  const AssignmentHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SubPage(
      title: 'Riwayat Jabatan',
      body: AsyncView(
        value: ref.watch(assignmentHistoryProvider),
        onRetry: () => ref.invalidate(assignmentHistoryProvider),
        builder: (h) => Column(
          children: [
            AppCard(
              child: Row(
                children: [
                  Expanded(child: _summary(h.serviceLength, 'Masa kerja')),
                  Expanded(child: _summary('${h.items.length} jabatan', 'Riwayat')),
                  Expanded(child: _summary(h.employmentStatus, 'Status kepegawaian')),
                ],
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < h.items.length; i++)
              _TimelineItem(
                assignment: h.items[i],
                isFirst: i == 0,
                isLast: i == h.items.length - 1,
              ),
          ],
        ),
      ),
    );
  }

  Widget _summary(String value, String label) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: AppText.custom(15, FontWeight.w700)),
      Text(label, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
    ],
  );
}

/// Satu penugasan di garis waktu: titik + garis di kiri, kartu di kanan.
class _TimelineItem extends StatelessWidget {
  const _TimelineItem({required this.assignment, required this.isFirst, required this.isLast});

  final Assignment assignment;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final a = assignment;
    final statusTone = switch (a.status) {
      'Definitif' => a.isCurrent ? Tone.green : Tone.neutral,
      _ => Tone.orange, // Plt, Plh, Pj, Ptr, Penugasan
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Titik & garis waktu.
          SizedBox(
            width: 26,
            child: Column(
              children: [
                Container(width: 2, height: 20, color: isFirst ? Colors.transparent : AppColors.borderStrong),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: a.isCurrent ? AppColors.primary : AppColors.surface,
                    border: Border.all(
                      color: a.isCurrent ? AppColors.primarySoft : AppColors.textFaint,
                      width: a.isCurrent ? 3 : 2,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(width: 2, color: isLast ? Colors.transparent : AppColors.borderStrong),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                borderColor: a.isCurrent ? AppColors.primary : AppColors.border,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(a.positionName, style: AppText.custom(15, FontWeight.w700))),
                        StatusPill(a.status, tone: statusTone),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(a.unitName, style: AppText.small),
                    const SizedBox(height: 6),
                    Text(a.periodLabel, style: AppText.custom(13, FontWeight.w600)),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.description_outlined, size: 14, color: AppColors.textSubtle),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'SK No. ${a.decreeNumber}'
                              '${a.decreeDate == null ? '' : ' · ${Fmt.date(a.decreeDate!)}'}',
                              style: AppText.caption,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
