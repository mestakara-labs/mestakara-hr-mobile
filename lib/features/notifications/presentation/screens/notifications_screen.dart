import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/notifications_entities.dart';
import '../notifications_providers.dart';

/// Layar "Notifikasi" (NOTIF-01, NOTIF-02): daftar dikelompokkan per waktu
/// (Hari ini, Kemarin, Sebelumnya).
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  /// true setelah "Tandai semua dibaca" ditekan: tampil dibaca seketika
  /// sambil menunggu server (dikembalikan bila server menolak).
  bool _allRead = false;

  Future<void> _markAllRead() async {
    setState(() => _allRead = true);
    final result = await ref.read(notificationActionsProvider).markAllRead();
    if (!mounted) return;
    if (result case Err(:final failure)) {
      setState(() => _allRead = false);
      showMessage(context, failure.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(notificationsProvider);

    return SubPage(
      title: 'Notifikasi',
      padding: EdgeInsets.zero,
      body: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(notificationsProvider),
        builder: (items) {
          final list = _allRead ? items.map((n) => n.markRead()).toList() : items;
          return _content(list);
        },
      ),
    );
  }

  Widget _content(List<AppNotification> items) {
    if (items.isEmpty) return const EmptyView('Belum ada notifikasi.');
    final unread = items.where((n) => !n.isRead).length;

    // Kelompokkan berdasarkan tanggal.
    final groups = <String, List<AppNotification>>{};
    for (final n in items) {
      groups.putIfAbsent(_groupOf(n.createdAt), () => []).add(n);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(child: Text('$unread belum dibaca', style: AppText.small)),
              if (unread > 0)
                GestureDetector(
                  onTap: _markAllRead,
                  child: Text('Tandai semua dibaca', style: AppText.custom(13, FontWeight.w600, AppColors.indigo)),
                ),
            ],
          ),
        ),
        for (final entry in groups.entries) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(entry.key, style: AppText.custom(11, FontWeight.w700, AppColors.textSubtle)),
          ),
          for (final n in entry.value) _NotificationTile(notification: n),
        ],
      ],
    );
  }

  String _groupOf(DateTime t) {
    final today = DateUtils.dateOnly(DateTime.now());
    final day = DateUtils.dateOnly(t);
    if (day == today) return 'HARI INI';
    if (day == today.subtract(const Duration(days: 1))) return 'KEMARIN';
    return 'SEBELUMNYA';
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification});

  final AppNotification notification;

  /// Ikon & warna per jenis notifikasi.
  (IconData, Tone) get _style => switch (notification.type) {
    'reminder_clock_in' => (Icons.login, Tone.green),
    'reminder_clock_out' => (Icons.event_available_outlined, Tone.blue),
    'period_lock' => (Icons.notifications_active_outlined, Tone.orange),
    'sync_success' => (Icons.cloud_done_outlined, Tone.green),
    'correction' => (Icons.edit_outlined, Tone.orange),
    'payslip_published' => (Icons.receipt_long_outlined, Tone.green),
    'approval_new' => (Icons.fact_check_outlined, Tone.blue),
    'overtime_submitted' => (Icons.more_time, Tone.orange),
    'request_approved' => (Icons.task_alt, Tone.green),
    'request_rejected' => (Icons.highlight_off, Tone.red),
    _ => (Icons.notifications_none, Tone.neutral),
  };

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final (icon, tone) = _style;
    final isToday = DateUtils.isSameDay(n.createdAt, DateTime.now()) ||
        DateUtils.isSameDay(n.createdAt, DateTime.now().subtract(const Duration(days: 1)));

    final tile = Container(
      decoration: BoxDecoration(
        color: n.isRead ? AppColors.surface : AppColors.primarySoft,
        border: const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: tone.background, shape: BoxShape.circle),
            child: Icon(icon, size: 20, color: tone.foreground),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(n.title, style: AppText.custom(14, FontWeight.w700))),
                    Text(isToday ? Fmt.time(n.createdAt) : Fmt.date(n.createdAt), style: AppText.caption),
                    if (!n.isRead) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.circle, size: 8, color: AppColors.primary),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(n.body, style: AppText.small),
              ],
            ),
          ),
        ],
      ),
    );
    final route = _routeOf(n);
    if (route == null) return tile;
    return InkWell(onTap: () => context.push(route), child: tile);
  }

  /// Tujuan saat notifikasi diketuk, atau null bila tidak bisa dibuka.
  static String? _routeOf(AppNotification n) {
    // Slip upah: buka slip periode itu (juga bila notifikasi dikirim ulang).
    if (n.opensPayslip) return '/payslips/${n.period}';
    return switch (n.type) {
      'approval_new' => '/approvals', // usulan lembur / izin baru dari bawahan
      'overtime_submitted' => '/overtime', // lembur diajukan Mandor untuk saya
      _ => null,
    };
  }
}
