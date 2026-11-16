import '../../features/wellbeing/domain/wellbeing_entities.dart';

/// Emoji & label tampilan untuk [Mood].
///
/// Fitur wellbeing tidak punya layar sendiri; mood ditampilkan di layar absen
/// (fitur attendance), karena itu berada di lib/shared/.
extension MoodLabels on Mood {
  String get emoji => switch (this) {
    Mood.senang => '😄',
    Mood.semangat => '🤩',
    Mood.biasa => '😐',
    Mood.lelah => '😔',
    Mood.stres => '😣',
  };

  String get label => switch (this) {
    Mood.senang => 'Senang',
    Mood.semangat => 'Semangat',
    Mood.biasa => 'Biasa',
    Mood.lelah => 'Lelah',
    Mood.stres => 'Stres',
  };
}
