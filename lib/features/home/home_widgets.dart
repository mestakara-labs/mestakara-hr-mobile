import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../core/formatters.dart';
import '../../shared/widgets/widgets.dart';
import '../attendance/domain/attendance_entities.dart';
import '../auth/domain/auth_entities.dart';
import 'home_api.dart';

/// Alamat aplikasi absen khusus Karyawan Tetap/PKWT (HOME-04).
/// TODO: ganti dengan tautan Play Store / deep link aplikasi yang benar.
const permanentStaffAppUrl = 'https://play.google.com/store/apps';

Future<void> openPermanentStaffApp(BuildContext context) async {
  final ok = await launchUrl(Uri.parse(permanentStaffAppUrl), mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) showMessage(context, 'Tidak dapat membuka aplikasi.', error: true);
}

/// Bagian atas beranda: avatar, salam, nama, jabatan, lonceng, dan chip.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.user, required this.online});

  final AppUser user;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final white70 = Colors.white.withValues(alpha: 0.75);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            InitialsAvatar(Fmt.initials(user.name), size: 48, solidOrange: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(Fmt.greeting(DateTime.now()), style: AppText.custom(13, FontWeight.w400, white70)),
                  Text(user.name, style: AppText.custom(18, FontWeight.w700, Colors.white)),
                  Text(
                    '${user.positionName} · ${user.subUnitName}',
                    style: AppText.custom(12, FontWeight.w400, const Color(0xFFC8EBD4)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Material(
              color: Colors.white.withValues(alpha: 0.12),
              shape: const CircleBorder(),
              child: IconButton(
                icon: const Icon(Icons.notifications_none, color: Colors.white),
                onPressed: () => context.push('/notifications'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _darkChip('NIK ${user.nik}'),
            _darkChip(user.employmentStatus),
            _onlineChip(online),
          ],
        ),
      ],
    );
  }

  Widget _darkChip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(text, style: AppText.custom(11, FontWeight.w600, Colors.white)),
  );

  /// Indikator koneksi (HOME-06).
  Widget _onlineChip(bool online) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: online ? AppColors.primary : AppColors.orange,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(online ? '● Online' : '● Offline', style: AppText.custom(11, FontWeight.w700, Colors.white)),
  );
}

/// Kartu putih utama: tanggal + jam berjalan + isi.
class ClockCardFrame extends StatelessWidget {
  const ClockCardFrame({super.key, required this.child, this.trailing});

  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x140F2820), blurRadius: 20, offset: Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Fmt.dayDate(now), style: AppText.smallStrong.copyWith(color: AppColors.textMuted)),
                    const LiveClock(),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Jam besar yang berganti setiap menit, mis. "07.52 WIB".
class LiveClock extends StatefulWidget {
  const LiveClock({super.key});

  @override
  State<LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<LiveClock> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(Fmt.time(_now), style: AppText.display(34)),
        const SizedBox(width: 6),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text('WIB', style: AppText.custom(13, FontWeight.w500, AppColors.textSubtle)),
        ),
      ],
    );
  }
}

/// Kotak "Masuk 07.02" / "Pulang --.--".
class ClockBox extends StatelessWidget {
  const ClockBox({super.key, required this.label, required this.clock, required this.isIn});

  final String label;
  final TodayClock? clock;
  final bool isIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isIn ? Icons.login : Icons.logout, size: 18, color: isIn ? AppColors.primary : AppColors.orange),
              const SizedBox(width: 6),
              Text(label, style: AppText.small),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            Fmt.time(clock?.time),
            style: AppText.custom(20, FontWeight.w700, clock == null ? AppColors.textFaint : AppColors.text),
          ),
        ],
      ),
    );
  }
}

/// Kotak angka berwarna untuk beranda atasan.
class CountBox extends StatelessWidget {
  const CountBox({super.key, required this.label, required this.value, required this.tone});

  final String label;
  final int value;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: tone.background, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.small),
          const SizedBox(height: 6),
          Text('$value', style: AppText.custom(22, FontWeight.w700, tone.foreground)),
        ],
      ),
    );
  }
}

/// Banner "2 absen belum terkirim" (HOME-05).
class PendingBanner extends StatelessWidget {
  const PendingBanner({super.key, required this.items});

  final List<QueuedEvent> items;

  @override
  Widget build(BuildContext context) {
    final first = items.first;
    return AppCard(
      color: AppColors.orangeSoft,
      borderColor: const Color(0xFFF8D9BC),
      onTap: () => context.push('/pending'),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.orange),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${items.length} absen belum terkirim', style: AppText.cardTitle),
                const SizedBox(height: 2),
                Text(
                  items.length == 1
                      ? '${first.title} ${Fmt.time(first.deviceTime)} tersimpan di HP. Dikirim otomatis saat ada sinyal.'
                      : 'Tersimpan aman di HP dan dikirim otomatis saat ada sinyal.',
                  style: AppText.small,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textSubtle),
        ],
      ),
    );
  }
}

/// Rekap kehadiran bulan berjalan (HOME-08).
class MonthRecap extends ConsumerWidget {
  const MonthRecap({super.key, required this.unsentCount});

  final int unsentCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(todayProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader('Rekap Kehadiran', trailing: Fmt.monthYear(DateTime.now())),
        Row(
          children: [
            Expanded(child: StatTile(value: '${t?.presentDays ?? '-'}', label: 'Hari hadir', color: AppColors.primary)),
            const SizedBox(width: 8),
            Expanded(child: StatTile(value: '${t?.lateMinutes ?? '-'}', label: 'Menit telat', color: AppColors.orange)),
            const SizedBox(width: 8),
            Expanded(child: StatTile(value: '${t?.outsideArea ?? '-'}', label: 'Luar area', color: AppColors.blue)),
            const SizedBox(width: 8),
            Expanded(child: StatTile(value: '$unsentCount', label: 'Tertunda', color: AppColors.indigo)),
          ],
        ),
      ],
    );
  }
}

/// Satu pintasan di menu Layanan.
class ServiceItem {
  const ServiceItem(this.label, this.icon, this.tone, this.path, {this.push = false});

  final String label;
  final IconData icon;
  final Tone tone;
  final String path;

  /// true = buka di atas beranda (bisa kembali). false = pindah tab.
  final bool push;
}

/// Grid 4 kolom menu Layanan (HOME-07).
class ServiceGrid extends StatelessWidget {
  const ServiceGrid({super.key, required this.items});

  final List<ServiceItem> items;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: GridView.count(
        crossAxisCount: 4,
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 16,
        childAspectRatio: 0.85,
        children: [
          for (final item in items)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => item.push ? context.push(item.path) : context.go(item.path),
              child: Column(
                children: [
                  IconTile(icon: item.icon, color: item.tone.foreground, background: item.tone.background, size: 52),
                  const SizedBox(height: 8),
                  Text(
                    item.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: AppText.custom(11, FontWeight.w500, AppColors.text),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Jadwal Senin–Minggu pekan ini.
class WeekScheduleRow extends ConsumerWidget {
  const WeekScheduleRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final week = ref.watch(weekScheduleProvider);
    final today = DateUtils.dateOnly(DateTime.now());

    return AsyncView(
      value: week,
      onRetry: () => ref.invalidate(weekScheduleProvider),
      builder: (days) => Row(
        children: [
          for (final d in days)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.5),
                child: _DayTile(day: d, isToday: d.date == today),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day, required this.isToday});

  final WeekDay day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final fg = isToday ? Colors.white : AppColors.text;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: isToday ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isToday ? AppColors.primary : AppColors.border),
      ),
      child: Column(
        children: [
          Text(Fmt.weekdayShort(day.date), style: AppText.custom(11, FontWeight.w500, isToday ? Colors.white70 : AppColors.textSubtle)),
          const SizedBox(height: 2),
          Text('${day.date.day}', style: AppText.custom(16, FontWeight.w700, fg)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: isToday
                  ? Colors.white.withValues(alpha: 0.2)
                  : (day.isOff ? AppColors.redSoft : AppColors.primarySoft),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              day.shiftName,
              style: AppText.custom(9.5, FontWeight.w600,
                  isToday ? Colors.white : (day.isOff ? AppColors.red : AppColors.primary)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Daftar aktivitas absen terakhir.
class RecentActivity extends ConsumerWidget {
  const RecentActivity({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(todayProvider).value?.recentEvents ?? [];
    if (events.isEmpty) return const EmptyView('Belum ada aktivitas absen.');

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          for (final (i, e) in events.take(4).indexed) ...[
            if (i > 0) const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  IconTile(
                    icon: e.isClockIn ? Icons.login : Icons.logout,
                    color: e.isClockIn ? AppColors.primary : AppColors.orange,
                    background: e.isClockIn ? AppColors.primarySoft : AppColors.orangeSoft,
                    size: 40,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.isClockIn ? 'Absen Masuk' : 'Absen Pulang', style: AppText.cardTitle),
                        Text('${Fmt.shortDayDate(e.time)} · ${e.locationName}', style: AppText.small),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(Fmt.time(e.time), style: AppText.custom(15, FontWeight.w700)),
                      const SizedBox(height: 2),
                      StatusPill(e.label, tone: e.label.startsWith('Terlambat') ? Tone.orange : Tone.green),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
