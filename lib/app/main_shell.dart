import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/domain/auth_entities.dart';
import '../features/auth/presentation/auth_providers.dart';
import 'theme.dart';

/// Satu tab di menu bawah.
class _Tab {
  const _Tab(this.path, this.label, this.icon);
  final String path;
  final String label;
  final IconData icon;
}

/// Tab yang tampil tergantung kemampuan pengguna (PRD bagian 3):
///  - Casual (absen sendiri) : Beranda, Riwayat, Jadwal, [Upah], Profil
///  - Atasan Tetap/PKWT      : Beranda, Riwayat (absen dicatat), Bawahan, Profil
///  - Tanpa fitur absen      : Beranda, Profil
List<_Tab> _tabsFor(Capabilities c) {
  const home = _Tab('/home', 'Beranda', Icons.home_outlined);
  const profile = _Tab('/profile', 'Profil', Icons.person_outline);

  if (c.canClockSelf) {
    return [
      home,
      const _Tab('/history', 'Riwayat', Icons.fingerprint),
      const _Tab('/schedule', 'Jadwal', Icons.calendar_today_outlined),
      if (c.canSelfService)
        const _Tab('/payslips', 'Upah', Icons.account_balance_wallet_outlined),
      profile,
    ];
  }
  if (c.canClockForSubordinates) {
    return [
      home,
      const _Tab('/recorded', 'Riwayat', Icons.fingerprint),
      const _Tab('/subordinates', 'Bawahan', Icons.groups_outlined),
      profile,
    ];
  }
  return [home, profile];
}

/// Kerangka halaman utama: isi tab + menu bawah.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).user;
    if (user == null) return const SizedBox.shrink();

    final tabs = _tabsFor(user.capabilities);
    final index = tabs.indexWhere((t) => location.startsWith(t.path));

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.primarySoft,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => AppText.custom(
              11,
              states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
              states.contains(WidgetState.selected) ? AppColors.primary : AppColors.textSubtle,
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.textSubtle,
            ),
          ),
        ),
        child: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: NavigationBar(
            height: 68,
            selectedIndex: index < 0 ? 0 : index,
            onDestinationSelected: (i) => context.go(tabs[i].path),
            destinations: [
              for (final t in tabs)
                NavigationDestination(icon: Icon(t.icon), label: t.label),
            ],
          ),
        ),
      ),
    );
  }
}
