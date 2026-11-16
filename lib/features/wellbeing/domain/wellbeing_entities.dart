/// Entity mood & curhat (lapisan domain, Dart murni).
///
/// Mood dan curhat tidak punya endpoint sendiri: keduanya ikut terkirim
/// di payload absen (lihat lib/shared/data/wellbeing_mapper.dart). Emoji & label
/// tampilan ada di lib/shared/labels/wellbeing_labels.dart (dipakai layar absen).
library;

/// Pilihan mood harian (MOOD-01). Nilai [api] dikirim ke server.
enum Mood {
  senang('senang'),
  semangat('semangat'),
  biasa('biasa'),
  lelah('lelah'),
  stres('stres');

  const Mood(this.api);

  final String api;

  static Mood? fromApi(String? value) {
    for (final m in Mood.values) {
      if (m.api == value) return m;
    }
    return null;
  }
}

/// Curhat yang ditulis saat absen (MOOD-02). Semua opsional (MOOD-03).
class MoodNote {
  const MoodNote({this.text = '', this.tags = const {}, this.anonymous = false});

  final String text;
  final Set<String> tags;
  final bool anonymous;

  /// true jika karyawan menulis curhat atau memilih pilihan cepat.
  bool get hasNote => text.trim().isNotEmpty || tags.isNotEmpty;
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
