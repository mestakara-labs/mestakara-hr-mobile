import '../../core/formatters.dart';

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

  /// "Blok A (50 m), Blok B (80 m)"
  String get locationsLabel =>
      locations.map((l) => '${l.name} (${l.radiusM} m)').join(', ');

  factory WorkGroup.fromJson(Map<String, dynamic> j) {
    final sup = j['supervisor'] as Map<String, dynamic>? ?? {};
    return WorkGroup(
      name: j['name'] ?? '-',
      subUnitName: j['sub_unit_name'] ?? '',
      workPattern: j['work_pattern'] ?? '-',
      employmentStatus: j['employment_status'] ?? '-',
      locations: [
        for (final l in (j['locations'] as List? ?? []))
          (name: l['name'] as String, radiusM: l['radius_m'] as num),
      ],
      weekPattern: (j['week_pattern'] as List? ?? []).map((e) => e.toString()).toList(),
      supervisorName: sup['name'] ?? '-',
      supervisorPosition: sup['position_name'] ?? '',
      supervisorPhone: sup['phone'],
      members: (j['members'] as List? ?? []).map((e) => GroupMember.fromJson(e)).toList(),
    );
  }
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

  factory GroupMember.fromJson(Map<String, dynamic> j) => GroupMember(
    name: j['name'] ?? '',
    positionName: j['position_name'] ?? '',
    todayCode: j['today_code'] ?? '-',
    isMe: j['is_me'] == true,
  );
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

  factory AssignmentHistory.fromJson(Map<String, dynamic> j) => AssignmentHistory(
    serviceLength: j['service_length'] ?? '-',
    employmentStatus: j['employment_status'] ?? '-',
    items: (j['items'] as List? ?? []).map((e) => Assignment.fromJson(e)).toList(),
  );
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

  /// "1 Jan 2025 – sekarang · 1 th 10 bln"
  String get periodLabel {
    final start = startDate == null ? '-' : Fmt.date(startDate!);
    final end = endDate == null ? 'sekarang' : Fmt.date(endDate!);
    return '$start – $end · $duration';
  }

  factory Assignment.fromJson(Map<String, dynamic> j) => Assignment(
    positionName: j['position_name'] ?? '',
    unitName: j['unit_name'] ?? '',
    startDate: parseDate(j['start_date']),
    endDate: parseDate(j['end_date']),
    duration: j['duration'] ?? '',
    status: j['assignment_status'] ?? '',
    decreeNumber: j['decree_number'] ?? '-',
    decreeDate: parseDate(j['decree_date']),
  );
}
