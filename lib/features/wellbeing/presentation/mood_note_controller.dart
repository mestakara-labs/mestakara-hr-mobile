import 'package:flutter/foundation.dart';

import '../../../shared/data/wellbeing_mapper.dart';
import '../domain/wellbeing_entities.dart';

/// State isian mood & curhat di layar absen. Semua opsional (MOOD-03).
///
/// Sengaja tetap ChangeNotifier milik layar absen (state form sementara);
/// akan dipindah ke Notifier absen saat fitur attendance direfactor (fase 4).
/// ClockScreen membaca nilainya saat tombol absen ditekan lewat [notePayload].
class MoodNoteController extends ChangeNotifier {
  Mood? mood;
  String text = '';
  final Set<String> tags = {};
  bool anonymous = false;

  void selectMood(Mood value) {
    mood = mood == value ? null : value; // tekan lagi = batal pilih
    notifyListeners();
  }

  void setText(String value) {
    text = value;
    notifyListeners();
  }

  void toggleTag(String tag) {
    tags.contains(tag) ? tags.remove(tag) : tags.add(tag);
    notifyListeners();
  }

  void setAnonymous(bool value) {
    anonymous = value;
    notifyListeners();
  }

  /// Curhat saat ini sebagai entity domain.
  MoodNote get note =>
      MoodNote(text: text, tags: Set.of(tags), anonymous: anonymous);

  bool get hasNote => note.hasNote;

  /// Bagian `note` pada payload absen (null bila tidak ada curhat).
  Map<String, dynamic>? notePayload() => moodNoteToJson(note);
}
