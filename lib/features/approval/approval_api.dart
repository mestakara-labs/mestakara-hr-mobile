import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'approval_models.dart';

/// Daftar pengajuan + ringkasannya.
class ApprovalList {
  const ApprovalList({required this.summary, required this.items});

  final ApprovalSummary summary;
  final List<ApprovalItem> items;
}

/// Panggilan API persetujuan oleh atasan (PRD 4.15, tahap 2).
class ApprovalApi {
  /// GET /mobile/approvals?status=pending|approved|rejected|all
  static Future<ApprovalList> list(String status) async {
    final res = await Api.dio.get(
      '/mobile/approvals',
      queryParameters: {'status': status},
    );
    final data = res.data['data'];
    return ApprovalList(
      summary: ApprovalSummary.fromJson(data['summary']),
      items: (data['items'] as List)
          .map((e) => ApprovalItem.fromJson(e))
          .toList(),
    );
  }

  /// GET /mobile/approvals/{id}
  static Future<ApprovalItem> detail(String id) async {
    final res = await Api.dio.get('/mobile/approvals/$id');
    return ApprovalItem.fromJson(res.data['data']);
  }

  /// POST /mobile/approvals/{id}/decision
  /// [decision]: 'approve' atau 'reject'. Penolakan wajib [reason] (APPR-04).
  static Future<void> decide(
    String id, {
    required String decision,
    String? reason,
    String? note,
  }) async {
    try {
      await Api.dio.post(
        '/mobile/approvals/$id/decision',
        data: {'decision': decision, 'reason': reason, 'note': note},
      );
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}

/// Daftar pengajuan per filter status.
final approvalsProvider = FutureProvider.autoDispose
    .family<ApprovalList, String>((ref, status) => ApprovalApi.list(status));

/// Detail satu pengajuan.
final approvalDetailProvider = FutureProvider.autoDispose
    .family<ApprovalItem, String>((ref, id) => ApprovalApi.detail(id));
