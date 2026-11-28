import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/organization_repository_impl.dart';
import '../domain/organization_entities.dart';

/// State layar kelompok kerja & riwayat jabatan (hanya baca, tanpa aksi).
/// Kegagalan muncul sebagai AsyncValue.error berisi Failure (ditampilkan
/// oleh AsyncView).

final workGroupProvider = FutureProvider.autoDispose<WorkGroup?>(
  (ref) async => (await ref.watch(organizationRepositoryProvider).workGroup())
      .valueOrThrow,
);

final orgChartProvider = FutureProvider.autoDispose<OrgChart>(
  (ref) async =>
      (await ref.watch(organizationRepositoryProvider).organization())
          .valueOrThrow,
);

final assignmentHistoryProvider = FutureProvider.autoDispose<AssignmentHistory>(
  (ref) async =>
      (await ref.watch(organizationRepositoryProvider).assignmentHistory())
          .valueOrThrow,
);
