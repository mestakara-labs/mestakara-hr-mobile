/// Entity fitur organisasi: kelompok kerja & riwayat jabatan (lapisan
/// domain, Dart murni).
///
/// Parsing JSON ada di data/organization_mapper.dart; teks tampilan
/// (label lokasi, periode jabatan) ada di presentation/organization_labels.dart.
library;

/// Kelompok kerja karyawan (ORG-01).
class WorkGroup {
  const WorkGroup({
    required this.name,
    required this.subUnitName,
    required this.workPattern,
    required this.employmentStatus,
    required this.locations,
    required this.weekPattern,
    required this.supervisorName,
    required this.supervisorPosition,
    required this.supervisorPhone,
    required this.members,
  });

  final String name;
  final String subUnitName;
  final String workPattern; // mis. "Shift Pagi"
  final String employmentStatus;
  final List<({String name, num radiusM})> locations;

  /// Kode shift Senin → Minggu, mis. ["P","P","P","P","P","L","L"].
  final List<String> weekPattern;
  final String supervisorName;
  final String supervisorPosition;
  final String? supervisorPhone;
  final List<GroupMember> members;
}

/// Anggota kelompok kerja.
class GroupMember {
  const GroupMember({
    required this.name,
    required this.positionName,
    required this.todayCode,
    required this.isMe,
  });

  final String name;
  final String positionName;

  /// Kode jadwal/kehadiran hari ini, mis. "P" (Pagi), "I" (Izin).
  final String todayCode;
  final bool isMe;
}

/// Ringkasan + daftar riwayat jabatan (ORG-02).
class AssignmentHistory {
  const AssignmentHistory({
    required this.serviceLength,
    required this.employmentStatus,
    required this.items,
  });

  final String serviceLength; // "2 th 10 bln"
  final String employmentStatus;
  final List<Assignment> items; // terbaru di atas
}

/// Satu penugasan jabatan.
class Assignment {
  const Assignment({
    required this.positionName,
    required this.unitName,
    required this.startDate,
    required this.endDate,
    required this.duration,
    required this.status,
    required this.decreeNumber,
    required this.decreeDate,
  });

  final String positionName;
  final String unitName;
  final DateTime? startDate;
  final DateTime? endDate; // null = masih menjabat
  final String duration;

  /// Definitif, Penugasan, Pj, Plt, Plh, Ptr.
  final String status;
  final String decreeNumber;
  final DateTime? decreeDate;

  bool get isCurrent => endDate == null;
}

/// Satu orang di bagan struktur organisasi.
class OrgPerson {
  const OrgPerson({
    required this.employeeId,
    required this.name,
    required this.initials,
    this.positionTitle,
    this.brmLevel,
    this.employmentStatus,
    this.badge,
    this.isDirectSupervisor = false,
  });

  final String employeeId;
  final String name;
  final String initials;
  final String? positionTitle;
  final int? brmLevel;
  final String? employmentStatus;

  /// "Tetap" | "PKWT" | "Casual" | "Daily Worker"; untuk saya "BRM-n".
  final String? badge;
  final bool isDirectSupervisor;
}

/// Struktur organisasi (GET /mobile/organization): atasan berjenjang sampai
/// puncak sub unit, saya, dan bawahan langsung.
class OrgChart {
  const OrgChart({
    required this.title,
    required this.supervisors,
    required this.me,
    required this.subordinates,
    required this.directSubordinateCount,
    required this.sourceNote,
  });

  final String title; // "Regu Petik A · Kebun Kertamanah"

  /// Urut dari yang TERTINGGI sampai atasan langsung.
  final List<OrgPerson> supervisors;
  final OrgPerson me;
  final List<OrgPerson> subordinates;
  final int directSubordinateCount;
  final String sourceNote;
}
