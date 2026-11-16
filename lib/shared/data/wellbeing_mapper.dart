import '../../features/wellbeing/domain/wellbeing_entities.dart';

/// Bagian `note` pada payload absen, atau null bila tidak ada curhat.
///
/// Diletakkan di lib/shared/ karena payload absen dirangkai oleh fitur
/// absensi (attendance_mapper.dart), sedangkan fitur hanya boleh import
/// `domain/` milik fitur lain (tool/check_imports.dart).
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
