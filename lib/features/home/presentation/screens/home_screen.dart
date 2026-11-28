import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../admin/presentation/admin_providers.dart';
import '../../../admin/presentation/widgets/admin_panel_card.dart';
import '../../../../app/providers.dart';
import '../../../../app/theme.dart';
import '../../../../core/connectivity.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../attendance/domain/attendance_entities.dart';
import '../../../auth/domain/auth_entities.dart';
import '../../domain/usecases/home_rules.dart';
import '../../domain/usecases/service_menu.dart';
import '../home_labels.dart';
import '../home_providers.dart';
import '../widgets/home_widgets.dart';

/// BERANDA (PRD 4.2). Isi layar tergantung kemampuan pengguna:
///
///  A. Absen sendiri (Casual)      → kartu jam + tombol Absen Masuk/Pulang
///  B. Hanya absenkan bawahan       → kartu jumlah bawahan + tombol Absenkan
///  C. Tidak punya fitur absen      → pesan penjelasan (HOME-04)
///
/// Di bawahnya (A & B): banner absen tertunda, rekap, menu Layanan,
/// jadwal minggu ini, dan aktivitas terakhir.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final caps = user.capabilities;
    final online = ref.watch(isOnlineProvider).isOnline;
    final queue = ref.watch(queueProvider).value ?? [];
    final unsent = unsentOf(queue);

    // Pasang pengingat absen dari jadwal (hasilnya tidak ditampilkan).
    if (caps.canClockSelf) ref.watch(shiftRemindersProvider);

    Future<void> refresh() async {
      ref.invalidate(todayProvider);
      ref.invalidate(weekScheduleProvider);
      ref.invalidate(subordinateCountsProvider);
      ref.invalidate(adminOverviewProvider);
      await ref.read(sessionProvider.notifier).refreshUser().catchError((_) {});
    }

    // Kartu utama sesuai jenis pengguna.
    final mainCard = switch (homeModeOf(caps)) {
      HomeMode.selfClock => SelfClockCard(online: online),
      HomeMode.supervisor => const SupervisorCard(),
      HomeMode.noAttendance => NoAttendanceCard(user: user),
    };

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Header hijau + kartu utama yang menumpang di atasnya.
          Stack(
            children: [
              const GreenHeader(height: 300, child: SizedBox.expand()),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    children: [
                      HomeHeader(user: user, online: online),
                      const SizedBox(height: 16),
                      mainCard,
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Panel Admin Sub Unit / Superadmin (peran web yang login di HP).
          if (user.admin case final admin?)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: AdminPanelCard(admin: admin),
            ),

          if (!caps.hasNoAttendance)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (unsent.isNotEmpty) PendingBanner(items: unsent),
                  if (caps.canClockSelf) MonthRecap(unsentCount: unsent.length),
                  const SectionHeader('Layanan'),
                  ServiceGrid(items: homeServices(caps)),
                  if (caps.canClockSelf) ...[
                    SectionHeader(
                      'Jadwal Minggu Ini',
                      trailing: 'Lihat semua',
                      onTrailingTap: () => context.go('/schedule'),
                    ),
                    const WeekScheduleRow(),
                    const SectionHeader('Aktivitas Terakhir'),
                    const RecentActivity(),
                  ] else ...[
                    const SizedBox(height: 16),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: MenuTile(
                        icon: Icons.fact_check_outlined,
                        title: 'Absen Bawahan yang Anda Catat',
                        subtitle: 'Lihat status kirim absen hari ini',
                        onTap: () => context.go('/recorded'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Kartu jam + tombol absen untuk karyawan Casual (HOME-01, HOME-02).
class SelfClockCard extends ConsumerWidget {
  const SelfClockCard({super.key, required this.online});

  final bool online;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final user = ref.watch(currentUserProvider);

    return ClockCardFrame(
      trailing: today.value?.shift == null
          ? null
          : StatusPill(today.value!.shift!.label, tone: Tone.green),
      child: AsyncView(
        value: today,
        onRetry: () => ref.invalidate(todayProvider),
        builder: (t) {
          final action = todayClockAction(t);
          final nextIsIn = action == TodayClockAction.clockIn;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${user.subUnitName} · '
                      '${online ? 'area dicek saat absen' : 'lokasi dari cache'}',
                      style: AppText.small,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: ClockBox(label: 'Masuk', clock: t.clockIn, isIn: true)),
                  const SizedBox(width: 10),
                  Expanded(child: ClockBox(label: 'Pulang', clock: t.clockOut, isIn: false)),
                ],
              ),
              const SizedBox(height: 14),
              if (action == TodayClockAction.dayOff)
                const AppButton(label: 'Hari ini libur', icon: Icons.event_busy, onPressed: null)
              else if (action == TodayClockAction.done)
                const AppButton(label: 'Absen hari ini selesai', icon: Icons.check, onPressed: null)
              else
                AppButton(
                  label: nextIsIn ? 'Absen Masuk' : 'Absen Pulang',
                  icon: Icons.location_on_outlined,
                  onPressed: () => context.push(nextIsIn ? '/clock/in' : '/clock/out'),
                ),
              const SizedBox(height: 10),
              Text(
                online
                    ? 'Area dicek dari GPS saat absen · lokasi kerja tersimpan untuk offline.'
                    : 'Mode offline: absen tetap tersimpan di HP dan diberi tanda offline.',
                textAlign: TextAlign.center,
                style: AppText.caption,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Kartu untuk atasan Tetap/PKWT yang hanya mengabsenkan bawahan (HOME-03).
class SupervisorCard extends ConsumerWidget {
  const SupervisorCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = ref.watch(subordinateCountsProvider);

    return ClockCardFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AsyncView(
            value: counts,
            onRetry: () => ref.invalidate(subordinateCountsProvider),
            builder: (c) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${c.total} bawahan Casual · posisi GPS Anda dipakai', style: AppText.small),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: CountBox(label: 'Sudah masuk', value: c.clockedIn, tone: Tone.green)),
                    const SizedBox(width: 10),
                    Expanded(child: CountBox(label: 'Belum masuk', value: c.notClockedIn, tone: Tone.orange)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppButton(
            label: 'Absenkan Bawahan',
            icon: Icons.group_add_outlined,
            onPressed: () => context.push('/proxy'),
          ),
          const SizedBox(height: 10),
          Text(
            'Absen diri Anda tetap lewat aplikasi absen khusus Karyawan Tetap/PKWT.',
            textAlign: TextAlign.center,
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}

/// Kartu untuk akun tanpa fitur absen (HOME-04).
class NoAttendanceCard extends StatelessWidget {
  const NoAttendanceCard({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return ClockCardFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Tidak ada fitur absen untuk akun ini', style: AppText.custom(17, FontWeight.w700)),
          const SizedBox(height: 10),
          Text(
            'Akun Anda berstatus ${user.employmentStatus} dan tidak memiliki '
            'bawahan Casual. Absen Anda dilakukan di aplikasi absen khusus '
            'Karyawan Tetap/PKWT.',
            style: AppText.body.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 20),
          AppButton(
            label: 'Buka Aplikasi Absen Tetap/PKWT',
            icon: Icons.open_in_new,
            onPressed: () => openPermanentStaffApp(context),
          ),
          const SizedBox(height: 10),
          Text(
            'Status yang tidak sesuai? Hubungi Superadmin untuk cek status kepegawaian.',
            textAlign: TextAlign.center,
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}
