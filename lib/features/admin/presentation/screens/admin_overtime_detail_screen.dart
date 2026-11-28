import 'dart:async';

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
import 'admin_overtime_approval_screen.dart' show OvertimePayRules;

/// Detail Lembur Karyawan + Sesuaikan (desain page 10).
///
/// Menampilkan pengajuan, cek absen pulang, estimasi upah & rinciannya.
/// Superadmin dengan lembur.sesuaikan bisa mengubah jam mulai/selesai dan
/// uraian (alasan wajib, nilai semula ditampilkan); durasi & upah dihitung
/// ulang server (calculate) sebelum disimpan. Jam selesai tidak boleh
/// melewati absen pulang (divalidasi server).
class AdminOvertimeDetailScreen extends ConsumerWidget {
  const AdminOvertimeDetailScreen({super.key, required this.id, this.adjust = false});

  final String id;

  /// Dibuka dari tombol "Sesuaikan": form penyesuaian langsung terbuka.
  final bool adjust;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SubPage(
      title: 'Detail Lembur',
      body: AsyncView(
        value: ref.watch(overtimeApprovalDetailProvider(id)),
        onRetry: () => ref.invalidate(overtimeApprovalDetailProvider(id)),
        builder: (item) => _DetailBody(item: item, adjust: adjust),
      ),
    );
  }
}

class _DetailBody extends ConsumerStatefulWidget {
  const _DetailBody({required this.item, this.adjust = false});

  final OvertimeApproval item;
  final bool adjust;

  @override
  ConsumerState<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends ConsumerState<_DetailBody> {
  late bool _adjusting = widget.adjust && widget.item.isPendingHr;
  late String _start = widget.item.requested.start;
  late String _end = widget.item.requested.end;
  late final _descCtrl = TextEditingController(text: widget.item.reason ?? '');
  final _reasonCtrl = TextEditingController();
  OvertimeEstimate? _estimate;
  String? _calcError;
  bool _busy = false;
  String? _error;

  OvertimeApproval get _i => widget.item;

  @override
  void initState() {
    super.initState();
    if (_adjusting) unawaited(_recalc());
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  bool get _changed =>
      _start != _i.requested.start ||
      _end != _i.requested.end ||
      _descCtrl.text.trim() != (_i.reason ?? '').trim();

  Future<void> _pick(bool isStart) async {
    final cur = (isStart ? _start : _end).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(cur[0]), minute: int.parse(cur[1])),
    );
    if (picked == null) return;
    final v = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() => isStart ? _start = v : _end = v);
    unawaited(_recalc());
  }

  /// Hitung ulang durasi & upah di server tanpa menyimpan.
  Future<void> _recalc() async {
    final result = await ref.read(adminActionsProvider).calculate(_i.id, _start, _end);
    if (!mounted) return;
    setState(() {
      switch (result) {
        case Ok(:final value):
          _estimate = value;
          _calcError = null;
        case Err(:final failure):
          _estimate = null;
          _calcError = failure.message;
      }
    });
  }

  Future<void> _approve() async {
    final adjusted = _adjusting && _changed;
    if (adjusted && _reasonCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Alasan penyesuaian wajib diisi.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final desc = _descCtrl.text.trim();
    final result = await ref.read(adminActionsProvider).approveOvertime(
      _i.id,
      adjusted
          ? OvertimeDecision(
              start: _start,
              end: _end,
              description: desc == (_i.reason ?? '').trim() ? null : desc,
              adjustmentReason: _reasonCtrl.text.trim(),
            )
          : const OvertimeDecision(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        showMessage(context, adjusted ? 'Lembur disesuaikan & disetujui.' : 'Lembur disetujui.');
        context.pop();
      case Err(:final failure):
        setState(() => _error = failure.message);
    }
  }

  Future<void> _reject() async {
    final input = await showRejectDialog(context, title: 'Tolak lembur?', codes: overtimeRejectCodes);
    if (input == null || !mounted) return;
    setState(() => _busy = true);
    final result = await ref.read(adminActionsProvider).rejectOvertimes([_i.id], input);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok(:final value) when value.failed.isEmpty:
        showMessage(context, 'Lembur ditolak.');
        context.pop();
      case Ok(:final value):
        setState(() => _error = value.failed.first);
      case Err(:final failure):
        setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = _i;
    final e = i.employee;
    final canAdjust =
        ref.watch(currentUserProvider).admin?.can(AdminAbility.overtimeAdjust) ?? false;
    final range = i.approved ?? i.requested;
    final cost = _estimate?.cost ?? i.approvedCost ?? i.requestedCost;
    final calc = _estimate?.calc ?? i.calcRequested;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Row(
            children: [
              InitialsAvatar(e.initials, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.name, style: AppText.cardTitle),
                    Text(
                      [e.positionTitle, e.workGroupName].whereType<String>().join(' · '),
                      style: AppText.caption,
                    ),
                    Text(
                      [e.subUnitName, e.statusShort].whereType<String>().join(' · '),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              StatusPill(
                switch (i.status) {
                  'approved' => 'Disetujui',
                  'rejected' => 'Ditolak',
                  _ => 'Menunggu',
                },
                tone: switch (i.status) {
                  'approved' => Tone.green,
                  'rejected' => Tone.red,
                  _ => Tone.orange,
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pengajuan Lembur', style: AppText.cardTitle),
              const SizedBox(height: 8),
              if (i.submittedByName != null)
                InfoRow(
                  'Diajukan oleh',
                  [i.submittedByName, i.submittedByTitle].whereType<String>().join(' · '),
                ),
              InfoRow('Tanggal', Fmt.shortDayDate(i.date)),
              if (i.shiftName != null) InfoRow('Shift', i.shiftName!),
              InfoRow('Jam mulai – selesai', '${hm(range.start)} – ${hm(range.end)}'),
              InfoRow('Durasi', minutesLabel(range.minutes)),
              if (i.isAdjusted)
                InfoRow(
                  'Semula diajukan',
                  '${hm(i.requested.start)} – ${hm(i.requested.end)}',
                ),
              const SizedBox(height: 6),
              Text('Uraian pekerjaan', style: AppText.caption),
              Text(i.approvedDescription ?? i.reason ?? '-', style: AppText.body),
              if (i.adjustmentReason != null) ...[
                const SizedBox(height: 6),
                Text('Alasan penyesuaian', style: AppText.caption),
                Text(i.adjustmentReason!, style: AppText.body),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Cek Absensi Hari Itu', style: AppText.cardTitle),
              const SizedBox(height: 8),
              InfoRow('Absen pulang', hm(i.clockOutAt)),
              if (i.endsAfterClockOut)
                InfoBanner(
                  'Absen pulang ${hm(i.clockOutAt)} lebih awal dari jam selesai lembur '
                  '${hm(i.requested.end)}. Jam selesai tidak boleh melewati absen pulang.',
                  icon: Icons.warning_amber_rounded,
                  color: AppColors.orange,
                  background: AppColors.orangeSoft,
                ),
            ],
          ),
        ),
        if (cost != null) ...[
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Estimasi upah lembur', style: AppText.small),
                Text(Fmt.rupiah(cost), style: AppText.display(26)),
                if (_estimate?.costDifference case final diff? when diff != 0)
                  Text(
                    'Selisih ${diff < 0 ? '−' : '+'}${Fmt.rupiah(diff.abs())} dari pengajuan',
                    style: AppText.caption,
                  ),
                if (calc != null) ...[
                  const SizedBox(height: 8),
                  if (calc.hourlyRate != null)
                    InfoRow('Upah sejam', Fmt.rupiah(calc.hourlyRate!)),
                  if (calc.firstHours > 0)
                    InfoRow(
                      'Jam ke-1 (${_num(calc.firstHours)} jam)',
                      '${_num(calc.firstMultiplier)}×'
                          '${calc.firstAmount == null ? '' : ' = ${Fmt.rupiah(calc.firstAmount!)}'}',
                    ),
                  if (calc.nextHours > 0)
                    InfoRow(
                      'Jam berikutnya (${_num(calc.nextHours)} jam)',
                      '${_num(calc.nextMultiplier)}×'
                          '${calc.nextAmount == null ? '' : ' = ${Fmt.rupiah(calc.nextAmount!)}'}',
                    ),
                ],
              ],
            ),
          ),
        ],
        if (i.isPendingHr && _adjusting) ...[
          const SizedBox(height: 12),
          _adjustCard(),
        ],
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: AppText.custom(12, FontWeight.w600, AppColors.red)),
        ],
        if (i.isPendingHr) ...[
          const SizedBox(height: 12),
          if (canAdjust && !_adjusting)
            AppButton(
              label: 'Sesuaikan Jam & Uraian',
              kind: ButtonKind.soft,
              onPressed: () {
                setState(() => _adjusting = true);
                unawaited(_recalc());
              },
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Tolak',
                  kind: ButtonKind.danger,
                  onPressed: _busy ? null : _reject,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: AppButton(
                  label: _adjusting && _changed
                      ? 'Simpan & Setujui'
                      : 'Setujui ${minutesLabel(i.requested.minutes)}',
                  loading: _busy,
                  onPressed: _calcError != null && _adjusting ? null : _approve,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        const OvertimePayRules(),
      ],
    );
  }

  Widget _adjustCard() {
    Widget timeBox(String label, String value, String original, bool isStart) => Expanded(
      child: InkWell(
        onTap: () => _pick(isStart),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.borderStrong),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.caption),
              Text(hm(value), style: AppText.custom(16, FontWeight.w700)),
              Text(
                value == original ? 'Tidak diubah' : 'Semula ${hm(original)}',
                style: AppText.caption,
              ),
            ],
          ),
        ),
      ),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Sesuaikan Lembur', style: AppText.cardTitle),
          const SizedBox(height: 8),
          Row(
            children: [
              timeBox('Jam mulai', _start, _i.requested.start, true),
              const SizedBox(width: 8),
              timeBox('Jam selesai', _end, _i.requested.end, false),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _calcError ??
                (_estimate == null
                    ? 'Menghitung…'
                    : 'Durasi dihitung ${minutesLabel(_estimate!.minutes)} '
                          '(semula ${minutesLabel(_i.requested.minutes)})'),
            style: AppText.custom(
              12,
              FontWeight.w600,
              _calcError == null ? AppColors.textMuted : AppColors.red,
            ),
          ),
          const SizedBox(height: 10),
          Text('Uraian pekerjaan', style: AppText.label),
          const SizedBox(height: 6),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
          ),
          Text('Semula: "${_i.reason ?? '-'}"', style: AppText.caption),
          const SizedBox(height: 10),
          Text('Alasan penyesuaian (wajib)', style: AppText.label),
          const SizedBox(height: 6),
          TextField(
            controller: _reasonCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Mis. absen pulang 18.10, jam selesai disesuaikan ke 18.00',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Perubahan jam & uraian tercatat di log audit dan terlihat oleh '
            'karyawan, pengaju & atasannya.',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }

  static String _num(num v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toString().replaceAll('.', ',');
}
