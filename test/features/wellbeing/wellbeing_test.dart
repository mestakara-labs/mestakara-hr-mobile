import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/features/wellbeing/data/wellbeing_mapper.dart';
import 'package:mestakara_hr_mobile/features/wellbeing/domain/wellbeing_entities.dart';
import 'package:mestakara_hr_mobile/features/wellbeing/presentation/mood_note_controller.dart';
import 'package:mestakara_hr_mobile/features/wellbeing/presentation/wellbeing_labels.dart';

void main() {
  test('Mood.fromApi mengenali nilai server, selain itu null', () {
    expect(Mood.fromApi('lelah'), Mood.lelah);
    expect(Mood.fromApi('marah'), isNull);
    expect(Mood.fromApi(null), isNull);
  });

  test('setiap Mood punya emoji & label', () {
    for (final m in Mood.values) {
      expect(m.emoji, isNotEmpty);
      expect(m.label, isNotEmpty);
    }
  });

  group('moodNoteToJson', () {
    test('tanpa curhat -> null', () {
      expect(moodNoteToJson(const MoodNote(text: '   ')), isNull);
    });

    test('teks di-trim, tag & anonim ikut terkirim', () {
      final json = moodNoteToJson(
        const MoodNote(
          text: '  Capek  ',
          tags: {'🤝 Kerja tim solid'},
          anonymous: true,
        ),
      );
      expect(json, {
        'text': 'Capek',
        'tags': ['🤝 Kerja tim solid'],
        'is_anonymous': true,
      });
    });

    test('hanya pilihan cepat tetap dianggap curhat', () {
      expect(moodNoteToJson(const MoodNote(tags: {'x'})), isNotNull);
    });
  });

  group('MoodNoteController', () {
    test('menekan mood yang sama membatalkan pilihan', () {
      final c = MoodNoteController()..selectMood(Mood.senang);
      expect(c.mood, Mood.senang);
      c.selectMood(Mood.senang);
      expect(c.mood, isNull);
    });

    test('notePayload mengikuti isian', () {
      final c = MoodNoteController();
      expect(c.notePayload(), isNull);
      c
        ..setText('Halo')
        ..toggleTag('a')
        ..setAnonymous(true);
      expect(c.notePayload(), {
        'text': 'Halo',
        'tags': ['a'],
        'is_anonymous': true,
      });
    });
  });
}
