import '../../../core/formatters.dart';
import '../domain/proxy_attendance_entities.dart';

/// Teks tampilan untuk absen oleh atasan.

/// "Andi Saputra" → "Andi S."
String shortPersonName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  return parts.length < 2 ? name : '${parts.first} ${parts[1][0]}.';
}

extension ProxyEventTypeLabel on ProxyEventType {
  /// "Masuk" / "Pulang"
  String get label => isClockIn ? 'Masuk' : 'Pulang';
}

extension SubordinateFilterLabel on SubordinateFilter {
  String get label => switch (this) {
    SubordinateFilter.notClockedIn => 'Belum masuk',
    SubordinateFilter.notClockedOut => 'Belum pulang',
    SubordinateFilter.all => 'Semua',
  };
}

extension SubordinateLabels on Subordinate {
  String get initials => Fmt.initials(name);

  String get shortName => shortPersonName(name);
}

extension RecordedEventLabels on RecordedEvent {
  String get initials => Fmt.initials(employeeName);
}
