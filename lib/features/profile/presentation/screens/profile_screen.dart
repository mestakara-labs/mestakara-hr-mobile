import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/env.dart';
import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../mock/mock_db.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/domain/auth_entities.dart';
import '../../../../app/providers.dart';

/// Layar "Profil" (tab). Desain: "Profil / Profil & Akun" (tahap 1) dan
/// "Tahap Berikutnya / Profil Lengkap" (pengguna layanan mandiri).
///
/// Isi: identitas, ringkasan kepegawaian, menu data kepegawaian,
/// akun & keamanan, tombol Keluar (ditolak bila ada absen tertunda, AUTH-11).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final selfService = user.capabilities.canSelfService;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _Header(user: user),
        Transform.translate(
          offset: const Offset(0, -28),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SummaryCard(user: user),
                _groupLabel(selfService ? 'DATA KEPEGAWAIAN' : 'DATA DIRI'),
                _menuCard([
                  MenuTile(
                    icon: Icons.person_outline,
                    title: 'Data Diri',
                    subtitle: 'Biodata, kontak & alamat',
                    onTap: () => context.push('/profile/personal'),
                  ),
                  MenuTile(
                    icon: Icons.account_tree_outlined,
                    title: 'Struktur Organisasi',
                    subtitle: 'Atasan berjenjang & bawahan langsung',
                    onTap: () => context.push('/profile/organization'),
                  ),
                  if (selfService) ...[
                    MenuTile(
                      icon: Icons.groups_outlined,
                      title: 'Kelompok Kerja',
                      subtitle: '${user.workGroupName} · lokasi absen & anggota',
                      onTap: () => context.push('/profile/work-group'),
                    ),
                    MenuTile(
                      icon: Icons.history,
                      title: 'Riwayat Jabatan',
                      subtitle: 'Penugasan & status (Definitif, Plt, Pj…)',
                      onTap: () => context.push('/profile/assignments'),
                    ),
                  ],
                ]),
                _groupLabel('AKUN & KEAMANAN'),
                _menuCard([
                  MenuTile(
                    icon: Icons.lock_outline,
                    title: 'Ganti Kata Sandi',
                    subtitle: 'Lupa kata sandi? Reset oleh Superadmin',
                    iconColor: AppColors.textMuted,
                    iconBackground: AppColors.surfaceSunken,
                    onTap: () => context.push('/profile/password'),
                  ),
                  // Perangkat terikat (AUTH-13): hanya info, tanpa panah.
                  MenuTile(
                    icon: Icons.smartphone,
                    title: 'Perangkat Terikat',
                    subtitle: user.deviceName == null
                        ? 'Belum ada data perangkat'
                        : '${user.deviceName} · sejak ${Fmt.date(user.deviceBoundAt ?? DateTime.now())}',
                    iconColor: AppColors.textMuted,
                    iconBackground: AppColors.surfaceSunken,
                  ),
                  MenuTile(
                    icon: Icons.help_outline,
                    title: 'Bantuan',
                    subtitle: 'Ganti HP? Hubungi Superadmin',
                    iconColor: AppColors.textMuted,
                    iconBackground: AppColors.surfaceSunken,
                    onTap: () => _showHelp(context),
                  ),
                ]),
                if (Env.useMock) ...[_groupLabel('MODE MOCKUP'), const _MockPanel()],
                const SizedBox(height: 20),
                AppButton(
                  label: 'Keluar',
                  icon: Icons.logout,
                  kind: ButtonKind.danger,
                  onPressed: () => _logout(context, ref),
                ),
                const SizedBox(height: 12),
                Center(child: Text('Absensi Mestakara v${Env.appVersion} · Android', style: AppText.caption)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _groupLabel(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 20, 0, 8),
    child: Text(text, style: AppText.custom(11, FontWeight.w700, AppColors.textSubtle)),
  );

  Widget _menuCard(List<Widget> tiles) => AppCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, t) in tiles.indexed) ...[if (i > 0) const Divider(height: 1), t],
      ],
    ),
  );

  /// Logout ditolak selama ada absen belum terkirim (AUTH-11).
  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final unsent = await ref.read(sessionProvider.notifier).logout();
    if (unsent > 0 && context.mounted) {
      await showAppDialog<void>(context, builder: (_) => _LogoutRefusedDialog(unsent: unsent));
    }
    // Jika berhasil, router otomatis pindah ke layar login.
  }

  void _showHelp(BuildContext context) {
    showInfoDialog(
      context,
      icon: Icons.help_outline_rounded,
      title: 'Bantuan',
      message:
          'Satu akun hanya untuk satu HP. Untuk pindah HP, lupa kata sandi, '
          'atau data yang tidak sesuai, hubungi Superadmin.',
    );
  }
}

/// Header hijau: avatar, nama, NIK, status.
class _Header extends StatelessWidget {
  const _Header({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return GreenHeader(
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Profil', style: AppText.custom(24, FontWeight.w700, Colors.white)),
              const SizedBox(height: 16),
              Row(
                children: [
                  InitialsAvatar(Fmt.initials(user.name), size: 64, solidOrange: true),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name, style: AppText.custom(18, FontWeight.w700, Colors.white)),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (user.nik.trim().isNotEmpty) 'NIK ${user.nik}',
                            if (user.registrationNumber.trim().isNotEmpty) 'No. Reg ${user.registrationNumber}',
                          ].join(' · '),
                          style: AppText.custom(12, FontWeight.w400, Colors.white70),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          children: [
                            _darkPill(user.employmentStatus),
                            _darkPill('● Aktif', color: AppColors.primaryBorder),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _darkPill(String text, {Color color = Colors.white}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(99)),
    child: Text(text, style: AppText.custom(11, FontWeight.w600, color)),
  );
}

/// Ringkasan kepegawaian dalam 2 kolom.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.user});

  final AppUser user;

  String get _attendanceFeature {
    final c = user.capabilities;
    if (c.canClockSelf && c.canClockForSubordinates) return 'Absen sendiri & bawahan';
    if (c.canClockSelf) return 'Absen sendiri';
    if (c.canClockForSubordinates) return 'Absenkan bawahan';
    return 'Tidak ada';
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Jabatan', user.positionName),
      ('Kelompok Kerja', user.workGroupName),
      ('Sub Unit', user.subUnitName),
      ('Atasan', user.supervisorName),
      ('Username', user.username),
      ('Fitur absen', _attendanceFeature),
    ];
    return AppCard(
      child: Wrap(
        runSpacing: 14,
        children: [
          for (final (label, value) in items)
            FractionallySizedBox(
              widthFactor: 0.5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppText.caption),
                  const SizedBox(height: 2),
                  Text(value, style: AppText.custom(14, FontWeight.w600)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Panel uji coba — hanya tampil bila USE_MOCK=true.
class _MockPanel extends StatefulWidget {
  const _MockPanel();

  @override
  State<_MockPanel> createState() => _MockPanelState();
}

class _MockPanelState extends State<_MockPanel> {
  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Simulasi offline', style: AppText.custom(14, FontWeight.w700)),
            subtitle: Text('Server mockup dianggap tidak terjangkau', style: AppText.caption),
            value: MockDb.simulateOffline,
            onChanged: (v) => setState(() => MockDb.simulateOffline = v),
          ),
          // Uji "Hapus akun role" di web saat aplikasi terbuka: profil belum
          // dimuat ulang, jadi panel admin baru hilang setelah 403 pertama.
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Simulasi cabut peran admin', style: AppText.custom(14, FontWeight.w700)),
            subtitle: Text(
              'Panel admin dibalas 403; buka menu panel admin untuk menguji',
              style: AppText.caption,
            ),
            value: MockDb.adminRevoked,
            onChanged: (v) => setState(() => MockDb.adminRevoked = v),
          ),
        ],
      ),
    );
  }
}

/// Dialog "Belum bisa keluar" (desain Profil / Logout Ditolak).
class _LogoutRefusedDialog extends StatelessWidget {
  const _LogoutRefusedDialog({required this.unsent});

  final int unsent;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: Icons.cloud_upload_outlined,
      tone: DialogTone.warning,
      title: 'Belum bisa keluar',
      message:
          'Masih ada $unsent absen yang belum terkirim. Jika keluar sekarang, '
          'absen bisa hilang. Sambungkan HP ke internet dan tunggu sampai semua terkirim.',
      actions: [
        DialogAction(
          'Lihat Absen Tertunda',
          onPressed: () {
            Navigator.pop(context);
            context.push('/pending');
          },
        ),
        DialogAction(
          'Tutup',
          kind: DialogButtonKind.outline,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
