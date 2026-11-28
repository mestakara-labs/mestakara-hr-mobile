import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/organization_entities.dart';
import '../organization_providers.dart';

/// Struktur Organisasi (desain page 08 "Bagan Atasan & Bawahan").
///
/// Atasan berjenjang dari yang tertinggi sampai atasan langsung, lalu
/// "Anda", lalu bawahan langsung. Hanya baca; data dari Master Organisasi.
class OrgChartScreen extends ConsumerWidget {
  const OrgChartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SubPage(
      title: 'Struktur Organisasi',
      body: AsyncView(
        value: ref.watch(orgChartProvider),
        onRetry: () => ref.invalidate(orgChartProvider),
        builder: (c) => _chart(c),
      ),
    );
  }

  Widget _chart(OrgChart c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (c.title.isNotEmpty) ...[
          Text(c.title, style: AppText.small, textAlign: TextAlign.center),
          const SizedBox(height: 12),
        ],
        for (final p in c.supervisors) ...[
          _PersonCard(person: p),
          const _Connector(),
        ],
        _PersonCard(person: c.me, isMe: true),
        if (c.subordinates.isNotEmpty) ...[
          const _Connector(),
          for (final p in c.subordinates)
            Padding(
              padding: const EdgeInsets.only(left: 24, bottom: 8),
              child: _PersonCard(person: p, compact: true),
            ),
        ],
        const SizedBox(height: 8),
        Text(
          [
            '${c.directSubordinateCount} bawahan langsung',
            if (c.sourceNote.isNotEmpty) c.sourceNote,
          ].join(' · '),
          style: AppText.caption,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.person,
    this.isMe = false,
    this.compact = false,
  });

  final OrgPerson person;
  final bool isMe;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = person;
    final name = isMe
        ? '${p.name} (Anda)'
        : p.isDirectSupervisor
        ? '${p.name} · Atasan langsung'
        : p.name;
    return Container(
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(
        color: isMe ? AppColors.primarySoft : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isMe ? AppColors.primary : AppColors.border,
          width: isMe ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          InitialsAvatar(
            p.initials,
            size: compact ? 36 : 44,
            tone: isMe ? Tone.green : Tone.neutral,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (p.positionTitle?.isNotEmpty ?? false)
                  Text(p.positionTitle!, style: AppText.caption),
                Text(name, style: AppText.custom(14, FontWeight.w700)),
              ],
            ),
          ),
          if (p.badge?.isNotEmpty ?? false)
            StatusPill(p.badge!, tone: isMe ? Tone.green : Tone.neutral),
        ],
      ),
    );
  }
}

/// Garis penghubung antar tingkat.
class _Connector extends StatelessWidget {
  const _Connector();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(width: 2, height: 16, color: AppColors.borderStrong),
  );
}
