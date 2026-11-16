import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/domain/auth_entities.dart';

/// Kerangka layar status besar (Absen Berhasil / Tersimpan / Diblokir):
/// header berwarna dengan ikon bulat, judul kecil, judul besar, keterangan;
/// lalu kartu rincian putih yang menumpuk di bawah header, dan tombol di bawah.
class StatusHeroPage extends StatelessWidget {
  const StatusHeroPage({
    super.key,
    required this.colors,
    required this.icon,
    required this.title,
    required this.bigText,
    required this.caption,
    required this.card,
    required this.banner,
    required this.buttons,
  });

  final List<Color> colors;
  final IconData icon;
  final String title; // "Absen Masuk Berhasil"
  final String bigText; // "07.52"
  final String caption; // "Selasa, 3 Nov 2026 · WIB"
  final Widget card;
  final Widget banner;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Stack(
          children: [
            GreenHeader(height: 380, colors: colors, child: const SizedBox.expand()),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                child: Column(
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: const BoxDecoration(color: Color(0x26FFFFFF), shape: BoxShape.circle),
                      child: Icon(icon, color: Colors.white, size: 36),
                    ),
                    const SizedBox(height: 20),
                    Text(title, style: AppText.custom(18, FontWeight.w700, Colors.white)),
                    const SizedBox(height: 6),
                    Text(bigText, textAlign: TextAlign.center, style: AppText.display(44, Colors.white)),
                    const SizedBox(height: 8),
                    Text(caption, textAlign: TextAlign.center,
                        style: AppText.custom(13, FontWeight.w500, const Color(0xFFC8EBD4))),
                    const SizedBox(height: 24),
                    card,
                    const SizedBox(height: 16),
                    banner,
                    const SizedBox(height: 32),
                    for (final b in buttons) ...[b, const SizedBox(height: 10)],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu putih berisi identitas karyawan di atas + baris rincian.
class PersonDetailCard extends StatelessWidget {
  const PersonDetailCard({super.key, required this.user, required this.rows});

  final AppUser user;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              InitialsAvatar(Fmt.initials(user.name), size: 48, solidOrange: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name, style: AppText.custom(15, FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('NIK ${user.nik} · ${user.employmentStatus}', style: AppText.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(),
          ...rows,
        ],
      ),
    );
  }
}
