import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/platform/device_integrity.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../../app/providers.dart';
import '../widgets/status_hero.dart';

/// Layar "Absen Diblokir – Integritas Perangkat" (SEC-01..04).
class BlockedScreen extends ConsumerWidget {
  const BlockedScreen({super.key, required this.integrity});

  final IntegrityResult integrity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    InfoRow check(String label, bool detected) => InfoRow(
      label,
      detected ? 'Terdeteksi' : 'Tidak terdeteksi',
      valueColor: detected ? AppColors.red : AppColors.primary,
    );

    return StatusHeroPage(
      colors: const [Color(0xFF6E1A1A), Color(0xFFA83434)],
      icon: Icons.gpp_maybe_outlined,
      title: 'Absen Diblokir',
      bigText: integrity.blockTitle,
      caption: integrity.blockMessage,
      card: PersonDetailCard(
        user: user,
        rows: [
          check('HP di-root', integrity.rooted),
          check('Lokasi palsu', integrity.mockedLocation),
          check('Emulator', integrity.emulator),
          InfoRow(
            'Mode developer',
            integrity.developerMode ? 'Aktif (tidak memblokir)' : 'Tidak aktif',
          ),
          const InfoRow('Absen', 'Tidak dicatat', valueColor: AppColors.red),
        ],
      ),
      banner: InfoBanner(
        'Jika menurut Anda deteksi ini salah, hubungi Admin SDM. '
        'Absen hari ini dapat dikoreksi manual oleh Admin SDM.',
        color: AppColors.red,
        background: AppColors.redSoft,
      ),
      buttons: [
        AppButton(label: 'Kembali ke Beranda', onPressed: () => context.go('/home')),
        AppButton(
          label: 'Hubungi Admin SDM',
          kind: ButtonKind.soft,
          onPressed: () => showMessage(
            context,
            'Silakan hubungi Admin SDM di kantor kebun untuk koreksi absen.',
            type: ToastType.info,
          ),
        ),
      ],
    );
  }
}
