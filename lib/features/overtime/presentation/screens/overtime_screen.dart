import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/overtime_entities.dart';
import '../overtime_labels.dart';
import '../overtime_providers.dart';
import '../widgets/overtime_widgets.dart';

/// Layar Lembur (desain page 06, OT-01, OT-02, OT-04).
///
/// - Tab "Pengajuan Saya": lembur saya per bulan (yang saya ajukan, yang
///   diajukan atasan untuk saya, dan yang dicatat admin).
/// - Tab "Usulan Bawahan" (bila punya bawahan): kiriman dari bawahan
///   langsung, baca saja; keputusannya lewat menu Persetujuan.
/// - Tombol "Ajukan Lembur" hanya untuk Mandor / BRM-5 ke atas.
class OvertimeScreen extends ConsumerStatefulWidget {
  const OvertimeScreen({super.key});

  @override
  ConsumerState<OvertimeScreen> createState() => _OvertimeScreenState();
}

class _OvertimeScreenState extends ConsumerState<OvertimeScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  int _tab = 0; // 0 = Pengajuan Saya, 1 = Usulan Bawahan

  void _shiftMonth(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta, 1));

  Future<void> _openForm() async {
    final sent = await context.push<bool>('/overtime/new');
    if (sent == true && mounted) {
      showMessage(context, 'Pengajuan lembur terkirim ke atasan.');
    }
  }

  void _openBatch(OvertimeBatch b) {
    if (b.batchId == null) return; // dicatat admin: tidak ada detail kiriman
    context.push('/overtime/batch/${b.batchId}');
  }

  @override
  Widget build(BuildContext context) {
    final caps = ref.watch(currentUserProvider).capabilities;
    final showTabs = caps.canApprove;
    final tab = showTabs ? _tab : 0;
    final mine = ref.watch(overtimeMonthProvider(_month));
    final rulesNote = mine.value?.rulesNote ?? '';

    return SubPage(
      title: 'Lembur',
      bottom: caps.canSubmitOvertime
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppButton(
                  label: 'Ajukan Lembur',
                  icon: Icons.add,
                  onPressed: _openForm,
                ),
                if (rulesNote.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    rulesNote,
                    style: AppText.caption,
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _monthPicker(),
          if (showTabs) ...[
            const SizedBox(height: 12),
            SegmentToggle(
              labels: const ['Pengajuan Saya', 'Usulan Bawahan'],
              selected: tab,
              onSelected: (i) => setState(() => _tab = i),
            ),
          ],
          const SizedBox(height: 12),
          if (tab == 0)
            AsyncView(
              value: mine,
              onRetry: () => ref.invalidate(overtimeMonthProvider(_month)),
              builder: (m) => _mine(m, caps.canSubmitOvertime),
            )
          else
            AsyncView(
              value: ref.watch(subordinateProposalsProvider(_month)),
              onRetry: () =>
                  ref.invalidate(subordinateProposalsProvider(_month)),
              builder: _proposals,
            ),
        ],
      ),
    );
  }

  Widget _monthPicker() {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => _shiftMonth(-1),
          ),
          Expanded(
            child: Text(
              Fmt.monthYear(_month),
              textAlign: TextAlign.center,
              style: AppText.custom(15, FontWeight.w700),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => _shiftMonth(1),
          ),
        ],
      ),
    );
  }

  Widget _mine(OvertimeMonth m, bool canSubmit) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _summary(m),
        if (!canSubmit) ...[
          const SizedBox(height: 12),
          const InfoBanner(
            'Lembur diajukan oleh Mandor / BRM-5 ke atas. Lembur yang '
            'diajukan untuk Anda tampil di sini.',
          ),
        ],
        const SectionHeader('Riwayat Pengajuan'),
        if (m.items.isEmpty)
          const EmptyView('Belum ada lembur di bulan ini.'),
        for (final b in m.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OvertimeBatchCard(
              batch: b,
              onTap: b.batchId == null ? null : () => _openBatch(b),
            ),
          ),
      ],
    );
  }

  Widget _summary(OvertimeMonth m) {
    final pay = m.estimatedPay;
    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              const IconTile(
                icon: Icons.more_time,
                color: AppColors.orange,
                background: AppColors.orangeSoft,
                size: 52,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total lembur bulan ini', style: AppText.small),
                    Text(otHours(m.totalHours), style: AppText.display(28)),
                    Text(
                      '${m.count} kali · ${m.typeLabel}',
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OvertimeMiniStat(
                  'Maks. per hari',
                  otHours(m.maxHoursPerDay),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OvertimeMiniStat(
                  'Maks. per minggu',
                  otHours(m.maxHoursPerWeek),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OvertimeMiniStat(
                  'Upah lembur',
                  pay == null ? '-' : Fmt.rupiah(pay),
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _proposals(SubordinateProposals p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Usulan lembur dari bawahan', style: AppText.small),
              Text(otHours(p.totalHours), style: AppText.display(28)),
              Text(
                '${p.proposalCount} usulan · ${p.peopleCount} orang · '
                'dari ${p.submitterCount} pengaju',
                style: AppText.small,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OvertimeMiniStat(
                      'Menunggu',
                      '${p.pending} usulan',
                      color: AppColors.orange,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OvertimeMiniStat(
                      'Disetujui',
                      '${p.approved + p.partial} usulan',
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OvertimeMiniStat(
                      'Ditolak',
                      '${p.rejected} usulan',
                      color: AppColors.red,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Persetujuan usulan dilakukan di menu Persetujuan.',
          style: AppText.caption,
        ),
        const SectionHeader('Usulan dari Bawahan'),
        if (p.items.isEmpty)
          const EmptyView('Belum ada usulan lembur dari bawahan.'),
        for (final b in p.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OvertimeBatchCard(
              batch: b,
              showSubmitter: true,
              onTap: () => _openBatch(b),
            ),
          ),
      ],
    );
  }
}
