/// Entity fitur lembur (lapisan domain, Dart murni).
///
/// Desain 28 Nov 2026: lembur diajukan Mandor / BRM-5 ke atas untuk diri
/// sendiri dan bawahannya. Satu dokumen = satu karyawan; dokumen yang
/// dikirim bersamaan dikelompokkan dalam satu kiriman ([OvertimeBatch],
/// batch_id). Superadmin bisa menyesuaikan jam & uraian per karyawan.
///
/// Parsing JSON ada di data/overtime_mapper.dart; teks tampilan ada di
/// presentation/overtime_labels.dart.
library;

/// Orang ringkas: pengaju kiriman, atau pengaju pada konflik.
class OvertimePerson {
  const OvertimePerson({
    required this.employeeId,
    required this.name,
    this.positionTitle,
  });

  final String employeeId;
  final String name;
  final String? positionTitle;
}

/// Keputusan atasan pengaju (tahap 1) pada satu kiriman.
class OvertimeSupervisorDecision {
  const OvertimeSupervisorDecision({
    required this.name,
    required this.decision,
    this.decidedAt,
  });

  final String name;
  final String decision; // approve | reject
  final DateTime? decidedAt;
}

/// Satu baris karyawan dalam kiriman lembur (= satu dokumen).
class OvertimeRow {
  const OvertimeRow({
    required this.employeeId,
    required this.name,
    required this.initials,
    required this.isSelf,
    required this.status,
    required this.startTime,
    required this.endTime,
    required this.hours,
    this.requestId,
    this.number,
    this.positionTitle,
    this.stage,
    this.approvedStartTime,
    this.approvedEndTime,
    this.approvedHours,
    this.approvedDescription,
    this.isAdjusted = false,
    this.adjustmentReason,
    this.rejectReason,
    this.noteForEmployee,
    this.decidedAt,
  });

  /// null untuk lembur yang dicatat admin tanpa pengajuan.
  final String? requestId;
  final String? number; // nomor dokumen
  final String employeeId;
  final String name;
  final String initials;
  final String? positionTitle;
  final bool isSelf;
  final String status; // pending | approved | rejected
  final String? stage; // pending_supervisor | pending_hr | approved | ...

  /// Jam DIAJUKAN, "HH:MM".
  final String startTime;
  final String endTime;
  final num hours;

  /// Jam & uraian yang DISETUJUI Superadmin (null bila belum disetujui).
  final String? approvedStartTime;
  final String? approvedEndTime;
  final num? approvedHours;
  final String? approvedDescription;

  /// Superadmin mengubah jam/uraian sebelum menyetujui.
  final bool isAdjusted;
  final String? adjustmentReason;
  final String? rejectReason;
  final String? noteForEmployee;
  final DateTime? decidedAt;

  bool get isApproved => status == 'approved';
  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';
}

/// Satu kiriman lembur (ITEM API): tanggal & jam yang diajukan sama untuk
/// semua karyawan di dalamnya.
class OvertimeBatch {
  const OvertimeBatch({
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.hours,
    required this.description,
    required this.type,
    required this.source,
    required this.status,
    required this.isMine,
    required this.includesSelf,
    required this.employeeCount,
    required this.forLabel,
    required this.employees,
    this.batchId,
    this.entryId,
    this.stage,
    this.submittedAt,
    this.submittedBy,
    this.supervisor,
  });

  /// null untuk lembur yang dicatat admin tanpa pengajuan.
  final String? batchId;
  final String? entryId;
  final DateTime date;
  final String startTime; // diajukan, "HH:MM"
  final String endTime;
  final num hours; // per orang
  final String description;
  final String type; // "Reguler" | "Lembur DW"
  final String source; // mobile | admin | system

  /// pending | approved | rejected | partial (sebagian disetujui).
  final String status;
  final String? stage; // pending_supervisor | pending_hr | null
  final DateTime? submittedAt;
  final OvertimePerson? submittedBy;

  /// Saya pengajunya.
  final bool isMine;
  final bool includesSelf;
  final int employeeCount;

  /// "Saya", "Saya + Rina Marlina", "Saya + 3 anggota", ...
  final String forLabel;
  final OvertimeSupervisorDecision? supervisor;

  /// Baris per karyawan; baris pertama = pengaju.
  final List<OvertimeRow> employees;

  /// Baris milik saya, bila saya termasuk di kiriman ini.
  OvertimeRow? get myRow {
    for (final r in employees) {
      if (r.isSelf) return r;
    }
    return null;
  }
}

/// Rekap lembur SAYA satu bulan (tab "Pengajuan Saya").
class OvertimeMonth {
  const OvertimeMonth({
    required this.totalHours,
    required this.count,
    required this.approvedHours,
    required this.pendingHours,
    required this.weekHours,
    required this.typeLabel,
    required this.maxHoursPerDay,
    required this.maxHoursPerWeek,
    required this.rulesNote,
    required this.items,
    this.estimatedPay,
    this.estimatedPayWithPending,
  });

  final num totalHours;
  final int count;
  final num approvedHours;
  final num pendingHours;
  final num weekHours;
  final String typeLabel; // "Lembur reguler"
  final num maxHoursPerDay;
  final num maxHoursPerWeek;

  /// Upah lembur yang sudah disetujui; null bila skema upah belum ada.
  final num? estimatedPay;

  /// Termasuk yang masih menunggu.
  final num? estimatedPayWithPending;

  /// Keterangan aturan dari Pengaturan Lembur di server (OT-04).
  final String rulesNote;
  final List<OvertimeBatch> items;
}

/// Usulan lembur dari bawahan LANGSUNG (tab "Usulan Bawahan", baca saja).
class SubordinateProposals {
  const SubordinateProposals({
    required this.totalHours,
    required this.proposalCount,
    required this.peopleCount,
    required this.submitterCount,
    required this.pending,
    required this.approved,
    required this.rejected,
    required this.partial,
    required this.items,
  });

  final num totalHours; // jam × orang
  final int proposalCount;
  final int peopleCount;
  final int submitterCount;
  final int pending;
  final int approved;
  final int rejected;
  final int partial;
  final List<OvertimeBatch> items;
}

/// Masalah satu karyawan untuk jam yang diajukan.
class OvertimeConflict {
  const OvertimeConflict({
    required this.employeeId,
    required this.employeeName,
    required this.reason,
    required this.message,
    this.batchId,
    this.date,
    this.startTime,
    this.endTime,
    this.submittedBy,
    this.status,
  });

  final String employeeId;
  final String employeeName;

  /// already_submitted | already_recorded | overlap_shift | too_early
  final String reason;

  /// Kalimat siap tampil dari server.
  final String message;

  /// Kiriman lain yang bentrok (already_submitted).
  final String? batchId;
  final DateTime? date;
  final String? startTime;
  final String? endTime;
  final OvertimePerson? submittedBy;
  final String? status; // pending | approved

  bool get isAlreadySubmitted => reason == 'already_submitted';
}

/// Karyawan yang bisa dipilih di form "Diajukan untuk".
class OvertimeCandidate {
  const OvertimeCandidate({
    required this.employeeId,
    required this.name,
    required this.initials,
    required this.isSelf,
    this.positionTitle,
    this.brmLevel,
    this.workGroupName,
    this.employmentStatus,
    this.conflict,
  });

  final String employeeId;
  final String name;
  final String initials;
  final String? positionTitle;
  final int? brmLevel;
  final String? workGroupName;
  final String? employmentStatus; // Tetap | PKWT | Casual | ...
  final bool isSelf;

  /// Terisi bila jam sudah dipilih dan karyawan ini tidak bisa diajukan.
  final OvertimeConflict? conflict;
}

/// Satu langkah alur persetujuan lembur.
class OvertimeApprovalStep {
  const OvertimeApprovalStep({
    required this.step,
    required this.role,
    required this.label,
    required this.name,
    this.positionTitle,
  });

  final int step;
  final String role; // supervisor | superadmin
  final String label; // "Atasan" | "Persetujuan akhir"
  final String name;
  final String? positionTitle;
}

/// Isi form pengajuan dari server: alur persetujuan + calon karyawan.
class OvertimeCandidates {
  const OvertimeCandidates({required this.approvalFlow, required this.items});

  final List<OvertimeApprovalStep> approvalFlow;
  final List<OvertimeCandidate> items;
}

/// Isian form "Ajukan Lembur" yang akan dikirim.
class OvertimeSubmission {
  const OvertimeSubmission({
    required this.employeeIds,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.description,
  });

  /// Karyawan yang diajukan (termasuk diri sendiri bila dipilih).
  final List<String> employeeIds;
  final DateTime date;
  final String startTime; // "HH:mm"
  final String endTime; // "HH:mm"
  final String description;
}

/// Hasil kirim pengajuan.
sealed class OvertimeSubmitOutcome {
  const OvertimeSubmitOutcome();
}

/// Terkirim; [batch] = kiriman yang baru dibuat.
final class OvertimeSubmitted extends OvertimeSubmitOutcome {
  const OvertimeSubmitted(this.batch);

  final OvertimeBatch batch;
}

/// Ditolak karena bentrok (422 overtime_conflict). TIDAK ADA dokumen yang
/// dibuat; kirim ulang tanpa karyawan di [conflicts] untuk melanjutkan.
final class OvertimeConflicted extends OvertimeSubmitOutcome {
  const OvertimeConflicted(this.conflicts);

  final List<OvertimeConflict> conflicts;
}
