import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mestakara_hr_mobile/features/wellbeing/domain/wellbeing_entities.dart';
import 'package:mestakara_hr_mobile/shared/data/wellbeing_mapper.dart';
import 'package:mestakara_hr_mobile/shared/labels/wellbeing_labels.dart';
import 'package:mestakara_hr_mobile/shared/widgets/mood_note_section.dart';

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

  // Pilih/batal pilih mood & isian curhat kini disimpan ClockController
  // (test/features/attendance/presentation/clock_controller_test.dart).
  group('MoodNoteSection', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

    testWidgets('menampilkan isian & meneruskan perubahan lewat callback', (tester) async {
      final events = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MoodNoteSection(
                mood: Mood.lelah,
                note: const MoodNote(tags: {'🤝 Kerja tim solid'}, anonymous: true),
                isClockIn: false,
                onMoodTap: (m) => events.add('mood:${m.api}'),
                onTextChanged: (t) => events.add('text:$t'),
                onTagTap: (t) => events.add('tag:$t'),
                onAnonymousChanged: (v) => events.add('anon:$v'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Mood Pulang Kerja'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

      await tester.tap(find.text('Senang'));
      await tester.enterText(find.byType(TextField), 'Halo');
      await tester.tap(find.text('💪 Hari yang produktif'));
      await tester.tap(find.byType(Switch));

      expect(events, [
        'mood:senang',
        'text:Halo',
        'tag:💪 Hari yang produktif',
        'anon:false',
      ]);
    });
  });
}
