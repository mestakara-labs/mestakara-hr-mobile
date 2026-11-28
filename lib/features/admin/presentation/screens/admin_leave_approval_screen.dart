import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/admin_entities.dart';
import '../admin_providers.dart';
import '../widgets/admin_widgets.dart';

/// Approval Izin — persetujuan akhir Superadmin (desain page 10).
///
/// Diputuskan PER KARYAWAN; centang beberapa (atau "Pilih semua") lalu
/// "Tolak (n)" / "Setujui Terpilih (n)". Semua izin di tab Menunggu sudah
/// disetujui atasan (status pending_hr).
class AdminLeaveApprovalScreen extends ConsumerStatefulWidget {
  const AdminLeaveApprovalScreen({super.key});

  @override
  ConsumerState<AdminLeaveApprovalScreen> createState() => _State();
}

class _State extends ConsumerState<AdminLeaveApprovalScreen> {
  String _status = 'pending_hr';
  final _selected = <String>{};
  bool _busy = false;

  Future<void> _approve(List<String> ids) async {
    setState(() => _busy = true);
    final result = await ref.read(adminActionsProvider).verifyLeaves(ids);
    _done(result, 'disetujui');
  }

  Future<void> _reject(List<String> ids) async {
    final input = await showRejectDialog(
      context,
      title: ids.length == 1 ? 'Tolak pengajuan izin?' : 'Tolak ${ids.length} pengajuan izin?',
      codes: leaveRejectCodes,
    );
    if (input == null || !mounted) return;
    setState(() => _busy = true);
    final result = await ref.read(adminActionsProvider).rejectLeaves(ids, input);
    _done(result, 'ditolak');
  }

  void _done(Result<AdminBulkResult> result, String verb) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _selected.clear();
    });
    switch (result) {
      case Ok(:final value):
        showMessage(context, bulkMessage(verb, value), error: value.failed.isNotEmpty);
      case Err(:final failure):
        showMessage(context, failure.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(leaveApprovalsProvider(_status));
    final pending = _status == 'pending_hr';
    final n = _selected.length;

    return SubPage(
      title: 'Approval Izin',
      bottom: pending && n > 0
          ? Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Tolak ($n)',
                    kind: ButtonKind.danger,
                    onPressed: _busy ? null : () => _reject(_selected.toList()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: AppButton(
                    label: 'Setujui Terpilih ($n)',
                    loading: _busy,
                    onPressed: () => _approve(_selected.toList()),
                  ),
                ),
              ],
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilterPills<String>(
            options: {
              'pending_hr': 'Menunggu${value.value == null || !pending ? '' : ' · ${value.value!.total}'}',
              'approved': 'Disetujui',
              'rejected': 'Ditolak',
            },
            selected: _status,
            onSelected: (v) => setState(() {
              _status = v;
              _selected.clear();
            }),
          ),
          const SizedBox(height: 10),
          if (pending)
            Text(
              'Persetujuan dilakukan per karyawan. Centang beberapa karyawan untuk '
              'menyetujui sekaligus; semua izin di sini sudah disetujui atasan.',
              style: AppText.caption,
            ),
          const SizedBox(height: 8),
          AsyncView(
            value: value,
            onRetry: () => ref.invalidate(leaveApprovalsProvider(_status)),
            builder: (page) {
              final ids = [for (final i in page.items) if (i.isPendingHr) i.id];
              final all = ids.isNotEmpty && ids.every(_selected.contains);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (pending && ids.isNotEmpty)
                    CheckboxListTile(
                      value: all,
                      onChanged: (_) => setState(
                        () => all ? _selected.clear() : _selected.addAll(ids),
                      ),
                      title: Text('Pilih semua karyawan', style: AppText.custom(13, FontWeight.w600)),
                      subtitle: Text('$n dari ${ids.length} dipilih', style: AppText.caption),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                  if (page.items.isEmpty) const EmptyView('Tidak ada pengajuan izin.'),
                  for (final item in page.items)
                    _LeaveCard(
                      item: item,
                      selected: _selected.contains(item.id),
                      onSelect: item.isPendingHr
                          ? (v) => setState(
                              () => v ? _selected.add(item.id) : _selected.remove(item.id),
                            )
                          : null,
                      onApprove: item.isPendingHr && !_busy ? () => _approve([item.id]) : null,
                      onReject: item.isPendingHr && !_busy ? () => _reject([item.id]) : null,
                    ),
                  if (page.hasMore)
                    Text(
                      'Menampilkan ${page.items.length} dari ${page.total}.',
                      style: AppText.caption,
                      textAlign: TextAlign.center,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LeaveCard extends StatelessWidget {
  const _LeaveCard({
    required this.item,
    required this.selected,
    this.onSelect,
    this.onApprove,
    this.onReject,
  });

  final LeaveApproval item;
  final bool selected;
  final ValueChanged<bool>? onSelect;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final i = item;
    final e = i.employee;
    final sameDay = DateUtils.isSameDay(i.start, i.end);
    final dates = sameDay
        ? Fmt.shortDayDate(i.start)
        : '${Fmt.shortDayDate(i.start)} – ${Fmt.shortDayDate(i.end)}';
    final time = i.timeStart == null ? '' : ' · ${hm(i.timeStart)} – ${hm(i.timeEnd)}';
    final (badge, tone) = switch (i.type) {
      'leave' => ('Cuti', Tone.blue),
      'field_duty' => ('Dinas Luar', Tone.indigo),
      _ => (i.summary.toLowerCase().contains('jam') ? 'Per jam' : 'Izin', Tone.orange),
    };
    final status = switch (i.status) {
      'approved' => const StatusPill('Disetujui', tone: Tone.green),
      'rejected' => const StatusPill('Ditolak', tone: Tone.red),
      _ => StatusPill(badge, tone: tone),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (onSelect != null)
                  Checkbox(
                    value: selected,
                    onChanged: (v) => onSelect!(v ?? false),
                    activeColor: AppColors.primary,
                  ),
                InitialsAvatar(e.initials, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.name, style: AppText.custom(14, FontWeight.w700)),
                      Text(
                        [e.positionTitle, e.subUnitName].whereType<String>().join(' · '),
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
                status,
              ],
            ),
            const SizedBox(height: 8),
            Text(i.summary, style: AppText.custom(14, FontWeight.w600)),
            Text('$dates$time', style: AppText.small),
            if (i.attachmentLabel != null)
              Text('Lampiran: ${i.attachmentLabel}', style: AppText.caption),
            if (i.supervisorName != null && i.supervisorDecision == 'approved')
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Disetujui atasan · ${i.supervisorName}'
                  '${i.supervisorDecidedAt == null ? '' : ' · ${Fmt.shortDayDate(i.supervisorDecidedAt!)}, ${Fmt.time(i.supervisorDecidedAt)}'}',
                  style: AppText.custom(11, FontWeight.w500, AppColors.primary),
                ),
              ),
            if (onApprove != null || onReject != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Tolak',
                      kind: ButtonKind.danger,
                      height: 40,
                      onPressed: onReject,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppButton(label: 'Setujui', height: 40, onPressed: onApprove),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
