import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../app/providers.dart';
import '../../../core/domain/result.dart';
import '../../attendance/attendance_queue.dart';
import '../data/proxy_attendance_repository_impl.dart';
import '../domain/proxy_attendance_entities.dart';
import '../domain/usecases/submit_proxy_attendance.dart';

/// State layar absen oleh atasan. Kegagalan muncul sebagai AsyncValue.error
/// berisi Failure (ditampilkan oleh AsyncView).

/// Absen yang dicatat hari ini. Dimuat ulang saat antrean berubah.
final recordedTodayProvider = FutureProvider<List<RecordedEvent>>((ref) async {
  ref.watch(queueProvider);
  return (await ref.watch(proxyAttendanceRepositoryProvider).recorded(DateTime.now()))
      .valueOrThrow;
});

/// Aksi absen oleh atasan.
final proxyAttendanceActionsProvider = Provider(ProxyAttendanceActions.new);

class ProxyAttendanceActions {
  ProxyAttendanceActions(this._ref);

  final Ref _ref;

  /// Satu halaman daftar bawahan (layar "Pilih Bawahan" memuat per halaman
  /// sambil digulir, jadi tidak lewat FutureProvider).
  Future<Result<SubordinatePage>> subordinates({
    required SubordinateFilter filter,
    String search = '',
    int page = 1,
  }) => _ref
      .read(proxyAttendanceRepositoryProvider)
      .subordinates(filter: filter, search: search, page: page);

  /// Absenkan bawahan terpilih (lihat [SubmitProxyAttendance]).
  /// Atasan pencatat = pengguna yang login.
  Future<Result<ProxyOutcome>> submit({
    required List<Subordinate> subordinates,
    required ProxyEventType eventType,
    required double latitude,
    required double longitude,
    required double accuracyM,
    required Map<String, dynamic> integrity,
  }) {
    final useCase = SubmitProxyAttendance(
      _ref.read(proxyAttendanceRepositoryProvider),
      newId: const Uuid().v4,
    );
    return useCase(
      ProxySubmission(
        recordedById: _ref.read(currentUserProvider).id,
        subordinates: subordinates,
        eventType: eventType,
        latitude: latitude,
        longitude: longitude,
        accuracyM: accuracyM,
        integrity: integrity,
      ),
    );
  }
}
