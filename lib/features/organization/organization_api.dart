import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/local_db.dart';
import 'organization_models.dart';

/// Panggilan API kelompok kerja & riwayat jabatan (PRD 4.16, hanya baca).
/// Keduanya disimpan di cache agar tetap bisa dilihat saat offline.
class OrganizationApi {
  /// GET /mobile/work-group
  static Future<WorkGroup> workGroup() async {
    final json = await cachedFetch('work_group', () async {
      final res = await Api.dio.get('/mobile/work-group');
      return res.data['data'];
    });
    return WorkGroup.fromJson(json);
  }

  /// GET /mobile/assignment-history
  static Future<AssignmentHistory> assignmentHistory() async {
    final json = await cachedFetch('assignment_history', () async {
      final res = await Api.dio.get('/mobile/assignment-history');
      return res.data['data'];
    });
    return AssignmentHistory.fromJson(json);
  }
}

final workGroupProvider = FutureProvider.autoDispose<WorkGroup>(
  (ref) => OrganizationApi.workGroup(),
);

final assignmentHistoryProvider = FutureProvider.autoDispose<AssignmentHistory>(
  (ref) => OrganizationApi.assignmentHistory(),
);
