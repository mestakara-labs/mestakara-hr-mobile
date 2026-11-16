import 'package:flutter/foundation.dart';

/// Pilihan mood harian (MOOD-01). Nilai [api] dikirim ke server.
enum Mood {
  senang('senang', '😄', 'Senang'),
  semangat('semangat', '🤩', 'Semangat'),
  biasa('biasa', '😐', 'Biasa'),
  lelah('lelah', '😔', 'Lelah'),
  stres('stres', '😣', 'Stres');

  const Mood(this.api, this.emoji, this.label);

  final String api;
  final String emoji;
  final String label;

  static Mood? fromApi(String? value) {
    for (final m in Mood.values) {
      if (m.api == value) return m;
    }
    return null;
  }
}

/// Pilihan cepat curhat (MOOD-02).
const quickNoteTags = [
  '💪 Hari yang produktif',
  '🤝 Kerja tim solid',
  '😵 Beban kerja berat',
  '💬 Ingin diskusi dengan atasan',
];

/// Batas panjang curhat (PRD 5).
const maxNoteLength = 500;

/// Isian mood & curhat di layar absen. Semua opsional (MOOD-03).
///
/// ClockScreen membaca nilainya saat tombol absen ditekan lewat [toPayload].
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

  /// true jika karyawan menulis curhat atau memilih pilihan cepat.
  bool get hasNote => text.trim().isNotEmpty || tags.isNotEmpty;

  /// Bagian `note` pada payload absen (null bila tidak ada curhat).
  Map<String, dynamic>? notePayload() => hasNote
      ? {'text': text.trim(), 'tags': tags.toList(), 'is_anonymous': anonymous}
      : null;
}
