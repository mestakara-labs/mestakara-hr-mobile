import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../domain/wellbeing_entities.dart';
import '../mood_note_controller.dart';
import '../wellbeing_labels.dart';

/// Bagian "Mood Hari Ini" + "Curhat Hari Ini" + "Kirim sebagai anonim"
/// di layar absen masuk/pulang (PRD 4.10).
class MoodNoteSection extends StatelessWidget {
  const MoodNoteSection({super.key, required this.controller, required this.isClockIn});

  final MoodNoteController controller;

  /// Judul & pertanyaan menyesuaikan jenis absen (MOOD-01).
  final bool isClockIn;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titleRow(
            isClockIn ? 'Mood Hari Ini' : 'Mood Pulang Kerja',
            isClockIn ? 'Bagaimana perasaanmu pagi ini?' : 'Bagaimana harimu?',
          ),
          const SizedBox(height: 10),
          _moodRow(),
          const SizedBox(height: 18),
          _titleRow('Curhat Hari Ini', 'Opsional'),
          const SizedBox(height: 4),
          Text(
            'Ruang aman untuk menyampaikan apa pun hari ini — hal menyenangkan, '
            'rasa lelah, atau kendala kerja. Ikut terkirim bersama absen.',
            style: AppText.small,
          ),
          const SizedBox(height: 10),
          TextField(
            maxLines: 4,
            maxLength: maxNoteLength,
            onChanged: controller.setText,
            decoration: InputDecoration(
              hintText: isClockIn
                  ? 'Ada yang ingin kamu sampaikan hari ini?'
                  : 'Bagaimana harimu? Tulis di sini…',
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final tag in quickNoteTags) _tagChip(tag)],
          ),
          const SizedBox(height: 12),
          _anonymousSwitch(),
        ],
      ),
    );
  }

  Widget _titleRow(String title, String hint) => Row(
    children: [
      Expanded(child: Text(title, style: AppText.custom(15, FontWeight.w700))),
      Text(hint, style: AppText.caption),
    ],
  );

  Widget _moodRow() => Row(
    children: [
      for (final mood in Mood.values)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: _moodButton(mood, controller.mood == mood),
          ),
        ),
    ],
  );

  Widget _moodButton(Mood mood, bool selected) => GestureDetector(
    onTap: () => controller.selectMood(mood),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: selected ? AppColors.primarySoft : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Text(mood.emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 4),
          Text(
            mood.label,
            style: AppText.custom(
              11,
              selected ? FontWeight.w700 : FontWeight.w500,
              selected ? AppColors.primaryDark : AppColors.textMuted,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _tagChip(String tag) {
    final selected = controller.tags.contains(tag);
    return GestureDetector(
      onTap: () => controller.toggleTag(tag),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: selected ? AppColors.primary : AppColors.borderStrong),
        ),
        child: Text(
          tag,
          style: AppText.custom(12, FontWeight.w500, selected ? AppColors.primaryDark : AppColors.textMuted),
        ),
      ),
    );
  }

  Widget _anonymousSwitch() => Container(
    padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
    decoration: BoxDecoration(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kirim sebagai anonim', style: AppText.custom(13, FontWeight.w700)),
              const SizedBox(height: 2),
              Text('Hanya dibaca tim SDM, nama Anda disembunyikan', style: AppText.caption),
            ],
          ),
        ),
        Switch(
          value: controller.anonymous,
          activeThumbColor: AppColors.primary,
          onChanged: controller.setAnonymous,
        ),
      ],
    ),
  );
}
