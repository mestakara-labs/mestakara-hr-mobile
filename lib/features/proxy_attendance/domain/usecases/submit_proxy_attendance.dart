import '../../../../core/domain/failure.dart';
import '../../../../core/domain/result.dart';
import '../proxy_attendance_entities.dart';
import '../proxy_attendance_repository.dart';

/// Mencatat absen bawahan oleh atasan (PROXY-05, PROXY-10).
///
/// Aturan:
///  - minimal satu bawahan dipilih;
///  - satu absen per bawahan, masing-masing dengan UUID sendiri (ATT-06);
///  - waktu absen = saat ini (tidak bisa diisi mundur), sama untuk semua;
///  - lokasi = GPS atasan, tanpa cek area (PROXY-06); tanpa mood & curhat
///    (MOOD-07);
///  - hasil per bawahan: diterima / ditolak server, atau menunggu sinyal
///    bila belum sempat terkirim.
class SubmitProxyAttendance {
  const SubmitProxyAttendance(
    this._repository, {
    required this.newId,
    this.now = DateTime.now,
  });

  final ProxyAttendanceRepository _repository;

  /// Pembuat UUID absen (ATT-06).
  final String Function() newId;

  /// Jam saat ini (diganti di tes).
  final DateTime Function() now;

  Future<Result<ProxyOutcome>> call(ProxySubmission submission) async {
    if (submission.subordinates.isEmpty) {
      return const Err(ValidationFailure('Pilih minimal satu bawahan.'));
    }

    final time = now();
    final entries = [
      for (final s in submission.subordinates)
        ProxyEntry(
          id: newId(),
          recordedById: submission.recordedById,
          subordinate: s,
          eventType: submission.eventType,
          time: time,
          latitude: submission.latitude,
          longitude: submission.longitude,
          accuracyM: submission.accuracyM,
          integrity: submission.integrity,
        ),
    ];

    switch (await _repository.submit(entries)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final results):
        return Ok(
          ProxyOutcome(
            eventType: submission.eventType,
            time: time,
            accuracyM: submission.accuracyM,
            items: [
              for (final e in entries)
                ProxyResultItem(
                  subordinate: e.subordinate,
                  status: switch (results[e.id]) {
                    null => ProxyItemStatus.waiting,
                    final r when r.accepted => ProxyItemStatus.accepted,
                    _ => ProxyItemStatus.rejected,
                  },
                  message: results[e.id]?.message,
                ),
            ],
          ),
        );
    }
  }
}
