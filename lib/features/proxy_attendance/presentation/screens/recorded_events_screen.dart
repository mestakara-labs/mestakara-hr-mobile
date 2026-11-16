import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/proxy_attendance_entities.dart';
import '../proxy_attendance_labels.dart';
import '../proxy_attendance_providers.dart';

/// Layar "Absen yang Saya Catat" (HIST-03): absen bawahan yang dicatat
/// atasan ini hari ini, termasuk yang masih menunggu sinyal atau ditolak.
class RecordedEventsScreen extends ConsumerWidget {
  const RecordedEventsScreen({super.key, this.showBack = false});

  /// true saat dibuka lewat push, false saat tampil sebagai tab "Riwayat".
  final bool showBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recorded = ref.watch(recordedTodayProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Absen yang Saya Catat'),
        automaticallyImplyLeading: false,
        leading: showBack
            ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop())
            : null,
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(recordedTodayProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            AsyncView(
              value: recorded,
              onRetry: () => ref.invalidate(recordedTodayProvider),
              builder: (items) => _content(items),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hanya absen yang Anda catat sebagai atasan.', style: AppText.small),
            const SizedBox(height: 10),
            AppButton(label: 'Absenkan Bawahan Lagi', onPressed: () => context.push('/proxy')),
          ],
        ),
      ),
    );
  }

  Widget _content(List<RecordedEvent> items) {
    int count(RecordedStatus status) => items.where((e) => e.status == status).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hari ini · ${Fmt.dayDate(DateTime.now())}', style: AppText.small),
              const SizedBox(height: 6),
              Text('${items.length} absen dicatat', style: AppText.display(26)),
              const SizedBox(height: 6),
              Text(
                '${count(RecordedStatus.accepted)} terkirim · '
                '${count(RecordedStatus.pending)} menunggu sinyal · '
                '${count(RecordedStatus.rejected)} ditolak',
                style: AppText.caption,
              ),
            ],
          ),
        ),
        const SectionHeader('Terbaru'),
        if (items.isEmpty) const EmptyView('Belum ada absen bawahan yang Anda catat hari ini.'),
        for (final e in items) ...[_tile(e), const SizedBox(height: 10)],
      ],
    );
  }

  Widget _tile(RecordedEvent e) {
    final type = e.isClockIn ? 'Masuk' : 'Pulang';
    final (tone, badge, detail) = switch (e.status) {
      RecordedStatus.pending => (Tone.orange, 'Menunggu', '$type ${Fmt.time(e.time)} · offline · jam HP'),
      RecordedStatus.rejected => (Tone.red, 'Ditolak', '$type ${Fmt.time(e.time)} · ditolak: ${e.message ?? '-'}'),
      RecordedStatus.accepted => (Tone.green, 'Berhasil', '$type ${Fmt.time(e.time)} · GPS Anda · terkirim'),
    };
    final isRejected = e.status == RecordedStatus.rejected;

    return AppCard(
      padding: const EdgeInsets.all(14),
      color: isRejected ? const Color(0xFFFFF7F7) : AppColors.surface,
      borderColor: isRejected ? const Color(0xFFF6D3D3) : AppColors.border,
      child: Row(
        children: [
          InitialsAvatar(e.initials, tone: isRejected ? Tone.red : Tone.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.employeeName, style: AppText.custom(15, FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
