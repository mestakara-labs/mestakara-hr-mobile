import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/organization_entities.dart';
import '../organization_labels.dart';
import '../organization_providers.dart';

/// Kelompok Kerja, hanya baca (desain: "Tahap Berikutnya / Kelompok Kerja",
/// ORG-01). Isi: kartu kelompok + pola minggu → atasan → daftar anggota.
class WorkGroupScreen extends ConsumerWidget {
  const WorkGroupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SubPage(
      title: 'Kelompok Kerja',
      body: AsyncView(
        value: ref.watch(workGroupProvider),
        onRetry: () => ref.invalidate(workGroupProvider),
        builder: (g) => g == null
            ? const EmptyView('Anda belum terdaftar di kelompok kerja (regu).')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _GroupCard(group: g),
                  const SizedBox(height: 16),
                  _SupervisorCard(group: g),
                  const SectionHeader('Anggota Kelompok'),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < g.members.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          _MemberRow(
                            member: g.members[i],
                            tone: _avatarTones[i % _avatarTones.length],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

const _avatarTones = [
  Tone.orange,
  Tone.blue,
  Tone.green,
  Tone.indigo,
  Tone.neutral,
];
const _weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

/// Kartu hijau gelap: nama kelompok, lokasi absen, pola kerja, pola minggu.
class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final WorkGroup group;

  @override
  Widget build(BuildContext context) {
    const light = Color(0xFFC8EBD4);
    return DarkSurface(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [AppColors.headerBottom, AppColors.headerTop],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              group.name,
              style: AppText.custom(20, FontWeight.w700, Colors.white),
            ),
            const SizedBox(height: 4),
            Text(
              '${group.subUnitName} · Lokasi absen: ${group.locationsLabel}',
              style: AppText.custom(12, FontWeight.w400, light),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(child: _fact('Pola Kerja', group.workPattern)),
                  Expanded(child: _fact('Status', group.employmentStatus)),
                  Expanded(
                    child: _fact('Anggota', '${group.members.length} orang'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < group.weekPattern.length && i < 7; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(child: _dayBox(_weekdays[i], group.weekPattern[i])),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _fact(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: AppText.custom(11, FontWeight.w500, const Color(0xFFC8EBD4)),
      ),
      const SizedBox(height: 2),
      Text(value, style: AppText.custom(14, FontWeight.w700, Colors.white)),
    ],
  );

  /// Kotak hari: hijau = masuk, gelap = libur (L).
  Widget _dayBox(String day, String code) {
    final off = code == 'L';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: off ? Colors.white.withValues(alpha: 0.1) : AppColors.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(day, style: AppText.custom(10, FontWeight.w500, Colors.white70)),
          Text(
            code,
            style: AppText.custom(
              13,
              FontWeight.w700,
              off ? const Color(0xFFFCA5A5) : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu atasan + tombol telepon.
class _SupervisorCard extends StatelessWidget {
  const _SupervisorCard({required this.group});

  final WorkGroup group;

  @override
  Widget build(BuildContext context) {
    final phone = group.supervisorPhone;
    return AppCard(
      child: Row(
        children: [
          InitialsAvatar(
            Fmt.initials(group.supervisorName),
            size: 48,
            tone: Tone.indigo,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusPill('Atasan', tone: Tone.orange),
                const SizedBox(height: 4),
                Text(
                  group.supervisorName,
                  style: AppText.custom(15, FontWeight.w700),
                ),
                Text(group.supervisorPosition, style: AppText.small),
              ],
            ),
          ),
          if (phone != null)
            IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primarySoft,
              ),
              icon: const Icon(Icons.call_outlined, color: AppColors.primary),
              onPressed: () => launchUrl(Uri.parse('tel:$phone')),
            ),
        ],
      ),
    );
  }
}

/// Satu baris anggota kelompok.
class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.tone});

  final GroupMember member;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final codeTone = member.todayCode == 'P' ? Tone.green : Tone.blue;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          InitialsAvatar(Fmt.initials(member.name), size: 40, tone: tone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.isMe ? '${member.name} (Anda)' : member.name,
                  style: AppText.custom(14, FontWeight.w600),
                ),
                Text(member.positionName, style: AppText.caption),
              ],
            ),
          ),
          StatusPill(member.todayCode, tone: codeTone),
        ],
      ),
    );
  }
}
