import '../domain/wellbeing_entities.dart';

/// Bagian `note` pada payload absen, atau null bila tidak ada curhat.
///
/// Isi curhat bersifat pribadi: jangan dicatat ke log atau dikirim ke
/// Sentry (PRD 6 Privasi).
Map<String, dynamic>? moodNoteToJson(MoodNote note) => note.hasNote
    ? {
        'text': note.text.trim(),
        'tags': note.tags.toList(),
        'is_anonymous': note.anonymous,
      }
    : null;
