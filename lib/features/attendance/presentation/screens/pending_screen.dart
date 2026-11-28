import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/connectivity.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/attendance_entities.dart';
import '../attendance_providers.dart';

/// Layar "Absen Tertunda" (SYNC-09): isi antrean di HP beserta statusnya,
/// dan tombol "Kirim Sekarang".
class PendingScreen extends ConsumerStatefulWidget {
  const PendingScreen({super.key});

  @override
  ConsumerState<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends ConsumerState<PendingScreen> {
  bool _sending = false;

  Future<void> _sendNow() async {
    setState(() => _sending = true);
    final results = await ref.read(syncQueueProvider)();
    if (!mounted) return;
    setState(() => _sending = false);
    final sent = results.values.where((r) => r.accepted).length;
    showMessage(
      context,
      results.isEmpty ? 'Belum terkirim. Periksa sinyal lalu coba lagi.' : '$sent absen terkirim.',
      type: results.isEmpty ? ToastType.warning : ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final queue = ref.watch(queueProvider);
    final online = ref.watch(isOnlineProvider).isOnline;
    final items = queue.value ?? [];

    return SubPage(
      title: 'Absen Tertunda',
      bottom: AppButton(
        label: 'Kirim Sekarang',
        icon: Icons.sync,
        loading: _sending,
        onPressed: items.isEmpty ? null : _sendNow,
      ),
      body: queue.isLoading && items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _content(items, online),
    );
  }

  Widget _content(List<QueuedEvent> items, bool online) {
    int count(QueueStatus s) => items.where((e) => e.status == s).length;
    final unsent = items.where((e) => e.status != QueueStatus.rejected).toList();
    final lastAttempt = items
        .map((e) => e.lastAttemptAt)
        .whereType<DateTime>()
        .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                unsent.isEmpty ? 'Semua absen sudah terkirim' : '${unsent.length} absen belum terkirim',
                style: AppText.custom(18, FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  StatusPill(online ? 'Online' : 'Offline', tone: online ? Tone.green : Tone.blue, dot: true),
                  const StatusPill('Kirim ulang otomatis'),
                ],
              ),
              if (lastAttempt != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 16, color: AppColors.textSubtle),
                    const SizedBox(width: 6),
                    Text(
                      'Percobaan terakhir ${Fmt.time(lastAttempt)}${online ? '' : ' · tidak ada sinyal'}',
                      style: AppText.small,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: StatTile(value: '${count(QueueStatus.pending)}', label: 'Menunggu', color: AppColors.orange)),
            const SizedBox(width: 8),
            Expanded(child: StatTile(value: '${count(QueueStatus.sending)}', label: 'Mengirim')),
            const SizedBox(width: 8),
            Expanded(child: StatTile(value: '${count(QueueStatus.rejected)}', label: 'Ditolak', color: AppColors.red)),
          ],
        ),
        SectionHeader('Antrean di HP'),
        if (items.isEmpty) const EmptyView('Tidak ada absen di antrean.', icon: Icons.cloud_done_outlined),
        for (final e in items.reversed) ...[_queueCard(e), const SizedBox(height: 10)],
        const SizedBox(height: 8),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const InfoRow('Kirim otomatis', 'Saat ada sinyal · tiap 15 mnt'),
              const InfoRow('Logout', 'Ditahan sampai terkirim'),
              const SizedBox(height: 6),
              Text('Penting', style: AppText.custom(13, FontWeight.w400, AppColors.textSubtle)),
              const SizedBox(height: 4),
              Text(
                'Absen dihapus dari HP hanya setelah server mengonfirmasi. Absen yang ditolak '
                'karena periode dikunci perlu dikoreksi oleh Superadmin.',
                style: AppText.custom(13, FontWeight.w500),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _queueCard(QueuedEvent e) {
    final rejected = e.status == QueueStatus.rejected;
    final (pillText, tone) = switch (e.status) {
      QueueStatus.pending => ('Menunggu', Tone.orange),
      QueueStatus.sending => ('Mengirim', Tone.blue),
      QueueStatus.rejected => ('Ditolak', Tone.red),
    };
    final who = e.kind == 'proxy' ? ' · ${e.payload['employee_name'] ?? 'bawahan'}' : '';

    return AppCard(
      color: rejected ? const Color(0xFFFFF7F7) : AppColors.surface,
      borderColor: rejected ? const Color(0xFFF2C4C4) : AppColors.border,
      child: Row(
        children: [
          IconTile(
            icon: rejected ? Icons.cancel_outlined : (e.isClockIn ? Icons.login : Icons.logout),
            color: rejected ? AppColors.red : AppColors.primary,
            background: rejected ? AppColors.redSoft : AppColors.primarySoft,
            size: 48,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${e.title}$who', style: AppText.custom(14, FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  rejected ? 'Ditolak: ${e.rejectReason ?? '-'}' : e.subtitle,
                  style: AppText.custom(12, FontWeight.w500, rejected ? AppColors.red : AppColors.textMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  rejected
                      ? 'Hubungi Superadmin untuk koreksi'
                      : '${e.isOffline ? 'Offline' : 'Online'} · jam HP ${Fmt.time(e.deviceTime)}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(Fmt.time(e.deviceTime), style: AppText.custom(18, FontWeight.w700)),
              const SizedBox(height: 4),
              StatusPill(pillText, tone: tone),
            ],
          ),
        ],
      ),
    );
  }
}
