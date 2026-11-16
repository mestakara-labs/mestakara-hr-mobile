import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/overtime_entities.dart';
import '../overtime_labels.dart';
import '../overtime_providers.dart';
import 'overtime_form_sheet.dart';

/// Layar Lembur (desain: "Tahap Berikutnya / Lembur", OT-01, OT-02, OT-04).
///
/// Alur: pilih bulan → rekap + catatan per hari → tombol "Catat Lembur"
/// membuka form (overtime_form_sheet.dart) → setelah terkirim, data dimuat
/// ulang otomatis (OvertimeActions.record).
class OvertimeScreen extends ConsumerStatefulWidget {
  const OvertimeScreen({super.key});

  @override
  ConsumerState<OvertimeScreen> createState() => _OvertimeScreenState();
}

class _OvertimeScreenState extends ConsumerState<OvertimeScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);

  void _shiftMonth(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta, 1));

  Future<void> _openForm(String rulesNote) async {
    final saved = await showOvertimeForm(context, rulesNote: rulesNote);
    if (saved == true && mounted) {
      showMessage(context, 'Lembur dicatat dan dikirim ke atasan untuk disetujui.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(overtimeMonthProvider(_month));
    final rulesNote = data.value?.rulesNote ?? '';

    return SubPage(
      title: 'Lembur',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(label: 'Catat Lembur', icon: Icons.add, onPressed: () => _openForm(rulesNote)),
          if (rulesNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(rulesNote, style: AppText.caption, textAlign: TextAlign.center),
          ],
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _monthPicker(),
          const SizedBox(height: 12),
          AsyncView(
            value: data,
            onRetry: () => ref.invalidate(overtimeMonthProvider(_month)),
            builder: (m) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _summary(m),
                const SectionHeader('Catatan Lembur'),
                if (m.items.isEmpty) const EmptyView('Belum ada lembur di bulan ini.'),
                for (final e in m.items)
                  Padding(padding: const EdgeInsets.only(bottom: 10), child: _EntryCard(entry: e)),
              ],
            ),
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
          IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _shiftMonth(-1)),
          Expanded(
            child: Text(Fmt.monthYear(_month), textAlign: TextAlign.center, style: AppText.custom(15, FontWeight.w700)),
          ),
          IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _shiftMonth(1)),
        ],
      ),
    );
  }

  Widget _summary(OvertimeMonth m) {
    String num2(num v) => v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);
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
                    Text('${num2(m.totalHours)} jam', style: AppText.display(28)),
                    Text('${m.count} kali · Lembur reguler', style: AppText.small),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _miniStat('Maks. per hari', '${num2(m.maxHoursPerDay)} jam')),
              const SizedBox(width: 8),
              Expanded(child: _miniStat('Maks. per minggu', '${num2(m.maxHoursPerWeek)} jam')),
              const SizedBox(width: 8),
              Expanded(child: _miniStat('Upah lembur', Fmt.rupiah(m.estimatedPay), AppColors.primary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, [Color color = AppColors.text]) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(12)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        FittedBox(child: Text(value, style: AppText.custom(14, FontWeight.w700, color))),
      ],
    ),
  );
}

/// Kartu satu catatan lembur.
class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});

  final OvertimeEntry entry;

  @override
  Widget build(BuildContext context) {
    final (statusText, statusTone) = switch (entry.status) {
      'pending' => ('Menunggu', Tone.orange),
      'rejected' => ('Ditolak', Tone.red),
      _ => (null, Tone.green), // disetujui: tidak perlu badge
    };

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(10)),
            child: Column(
              children: [
                Text('${entry.date.day}', style: AppText.custom(17, FontWeight.w700, AppColors.orange)),
                Text(
                  Fmt.weekdayShort(entry.date).toUpperCase(),
                  style: AppText.custom(9, FontWeight.w600, AppColors.orange),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(entry.timeRange, style: AppText.custom(15, FontWeight.w700))),
                    Text(entry.hoursLabel, style: AppText.custom(14, FontWeight.w700, AppColors.orange)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(entry.description, style: AppText.small),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusPill(entry.type, tone: Tone.indigo),
                    StatusPill(entry.sourceLabel, tone: Tone.neutral),
                    if (statusText != null) StatusPill(statusText, tone: statusTone),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
