import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/domain/auth_entities.dart';
import '../../domain/admin_entities.dart';
import '../admin_providers.dart';
import '../widgets/admin_widgets.dart';

/// Approval Lembur — persetujuan akhir Superadmin (desain page 10).
///
/// Dikelompokkan per kiriman ("Diajukan [Mandor] · N karyawan"), diputuskan
/// per karyawan. Centang beberapa → "Tolak (n)" / "Setujui Terpilih (n)"
/// (disetujui sesuai jam diajukan). "Sesuaikan" membuka detail untuk
/// mengubah jam & uraian sebelum menyetujui.
class AdminOvertimeApprovalScreen extends ConsumerStatefulWidget {
  const AdminOvertimeApprovalScreen({super.key});

  @override
  ConsumerState<AdminOvertimeApprovalScreen> createState() => _State();
}

class _State extends ConsumerState<AdminOvertimeApprovalScreen> {
  String _status = 'pending_hr';
  final _selected = <String>{};
  bool _busy = false;

  Future<void> _approve(List<String> ids) async {
    setState(() => _busy = true);
    _done(await ref.read(adminActionsProvider).approveOvertimes(ids), 'disetujui');
  }

  Future<void> _reject(List<String> ids) async {
    final input = await showRejectDialog(
      context,
      title: ids.length == 1 ? 'Tolak lembur?' : 'Tolak ${ids.length} lembur?',
      codes: overtimeRejectCodes,
    );
    if (input == null || !mounted) return;
    setState(() => _busy = true);
    _done(await ref.read(adminActionsProvider).rejectOvertimes(ids, input), 'ditolak');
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
    final admin = ref.watch(currentUserProvider).admin;
    final canAdjust = admin?.can(AdminAbility.overtimeAdjust) ?? false;
    final value = ref.watch(overtimeApprovalsProvider(_status));
    final pending = _status == 'pending_hr';
    final n = _selected.length;
    final selectedItems = [
      for (final i in value.value?.items ?? const <OvertimeApproval>[])
        if (_selected.contains(i.id)) i,
    ];
    final estimate = selectedItems.fold<int>(0, (a, i) => a + (i.requestedCost ?? 0));
    final minutes = selectedItems.fold<int>(0, (a, i) => a + i.requested.minutes);

    return SubPage(
      title: 'Approval Lembur',
      bottom: pending && n > 0
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$n karyawan dipilih · ${minutesLabel(minutes)}'
                  '${estimate > 0 ? ' · estimasi ${Fmt.rupiah(estimate)}' : ''}',
                  style: AppText.caption,
                ),
                const SizedBox(height: 6),
                Row(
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
              'Persetujuan dilakukan per karyawan. Semua lembur di sini sudah '
              'disetujui atasan pengaju${canAdjust ? '; Anda dapat menyesuaikan jam & uraian sebelum menyetujui' : ''}.',
              style: AppText.caption,
            ),
          const SizedBox(height: 8),
          AsyncView(
            value: value,
            onRetry: () => ref.invalidate(overtimeApprovalsProvider(_status)),
            builder: (page) => _list(page, pending, canAdjust),
          ),
          const SizedBox(height: 12),
          const OvertimePayRules(),
        ],
      ),
    );
  }

  Widget _list(Paged<OvertimeApproval> page, bool pending, bool canAdjust) {
    final groups = <String, List<OvertimeApproval>>{};
    for (final i in page.items) {
      groups.putIfAbsent(i.batchId, () => []).add(i);
    }
    final ids = [for (final i in page.items) if (i.isPendingHr) i.id];
    final all = ids.isNotEmpty && ids.every(_selected.contains);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pending && ids.isNotEmpty)
          CheckboxListTile(
            value: all,
            onChanged: (_) => setState(() => all ? _selected.clear() : _selected.addAll(ids)),
            title: Text('Pilih semua karyawan', style: AppText.custom(13, FontWeight.w600)),
            subtitle: Text('${_selected.length} dari ${ids.length} dipilih', style: AppText.caption),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
        if (page.items.isEmpty) const EmptyView('Tidak ada pengajuan lembur.'),
        for (final g in groups.values) _group(g, canAdjust),
      ],
    );
  }

  Widget _group(List<OvertimeApproval> items, bool canAdjust) {
    final f = items.first;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Diajukan ${f.submittedByName ?? '-'}'
            '${f.submittedByTitle == null ? '' : ' · ${f.submittedByTitle}'}',
            style: AppText.custom(14, FontWeight.w700),
          ),
          Text(
            [
              f.employee.subUnitName,
              Fmt.shortDayDate(f.date),
              if (f.supervisorName != null) 'disetujui atasan ${f.supervisorName}',
            ].whereType<String>().join(' · '),
            style: AppText.caption,
          ),
          Text('${items.length} karyawan', style: AppText.caption),
          const SizedBox(height: 8),
          for (final i in items)
            _OvertimeRow(
              item: i,
              selected: _selected.contains(i.id),
              onSelect: i.isPendingHr
                  ? (v) => setState(() => v ? _selected.add(i.id) : _selected.remove(i.id))
                  : null,
              onReject: i.isPendingHr && !_busy ? () => _reject([i.id]) : null,
              onApprove: i.isPendingHr && !_busy ? () => _approve([i.id]) : null,
              onAdjust: i.isPendingHr && canAdjust
                  ? () => context.push('/admin/approval/overtime/${i.id}?adjust=1')
                  : null,
              onOpen: () => context.push('/admin/approval/overtime/${i.id}'),
            ),
        ],
      ),
    );
  }
}

class _OvertimeRow extends StatelessWidget {
  const _OvertimeRow({
    required this.item,
    required this.selected,
    required this.onOpen,
    this.onSelect,
    this.onReject,
    this.onApprove,
    this.onAdjust,
  });

  final OvertimeApproval item;
  final bool selected;
  final ValueChanged<bool>? onSelect;
  final VoidCallback? onReject;
  final VoidCallback? onApprove;
  final VoidCallback? onAdjust;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final i = item;
    final range = i.approved ?? i.requested;
    final check = i.clockOutAt == null
        ? null
        : i.endsAfterClockOut
        ? ('Pulang ${hm(i.clockOutAt)}', Tone.orange)
        : ('Sesuai absen', Tone.green);
    final cost = i.approvedCost ?? i.requestedCost;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: onOpen,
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
                InitialsAvatar(i.employee.initials, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(i.employee.name, style: AppText.custom(14, FontWeight.w700)),
                      Text(
                        [i.employee.positionTitle, i.employee.statusShort]
                            .whereType<String>()
                            .join(' · '),
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
                if (check != null) StatusPill(check.$1, tone: check.$2),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${hm(range.start)} – ${hm(range.end)} · ${minutesLabel(range.minutes)}'
              '${i.isAdjusted ? ' · disesuaikan' : ''}',
              style: AppText.custom(14, FontWeight.w600),
            ),
            if ((i.approvedDescription ?? i.reason) != null)
              Text(i.approvedDescription ?? i.reason!, style: AppText.small),
            if (cost != null)
              Text(
                'Estimasi upah lembur ${Fmt.rupiah(cost)}',
                style: AppText.custom(12, FontWeight.w600, AppColors.primary),
              ),
            if (!i.isPendingHr)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: StatusPill(
                  i.status == 'approved' ? 'Disetujui' : 'Ditolak',
                  tone: i.status == 'approved' ? Tone.green : Tone.red,
                ),
              ),
            if (onApprove != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: AppButton(
                      label: 'Tolak',
                      kind: ButtonKind.danger,
                      height: 40,
                      onPressed: onReject,
                    ),
                  ),
                  if (onAdjust != null) ...[
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 4,
                      child: AppButton(
                        label: 'Sesuaikan',
                        kind: ButtonKind.soft,
                        height: 40,
                        onPressed: onAdjust,
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 3,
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

/// Keterangan cara menghitung upah lembur (PP 35/2021).
class OvertimePayRules extends StatelessWidget {
  const OvertimePayRules({super.key});

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String text) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.custom(12, FontWeight.w700)),
          Text(text, style: AppText.caption),
        ],
      ),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cara Menghitung Upah Lembur', style: AppText.cardTitle),
          row(
            'Upah sejam',
            '1/173 × upah sebulan. Karyawan harian/casual: upah sebulan = upah '
                'harian × 25 (6 hari kerja).',
          ),
          row('Hari kerja', 'Jam ke-1 = 1,5 × upah sejam; jam ke-2 dan seterusnya = 2 × upah sejam.'),
          row(
            'Hari istirahat / libur resmi',
            'Jam ke-1 s.d. 7 = 2×; jam ke-8 = 3×; jam ke-9 s.d. 11 = 4× upah sejam.',
          ),
          row('Batas', 'Maksimal 4 jam per hari dan 18 jam per minggu per karyawan.'),
          const SizedBox(height: 8),
          Text(
            'Dasar: PP 35/2021 · angka dihitung server dari Pengaturan Lembur.',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}
