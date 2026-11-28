import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/payroll_entities.dart';
import '../payroll_providers.dart';

/// Tab "Upah" (desain: "Tahap Berikutnya / Upah", PAY-01, PAY-02, PAY-06).
///
/// Alur: muat daftar slip → kartu hijau = slip periode terbaru →
/// daftar riwayat slip → ketuk salah satu untuk membuka rincian.
class PayslipsScreen extends ConsumerWidget {
  const PayslipsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slips = ref.watch(payslipsProvider);
    final hidden = ref.watch(hideAmountProvider);

    return TabPage(
      title: 'Upah',
      onRefresh: () => ref.refresh(payslipsProvider.future),
      children: [
        AsyncView(
          value: slips,
          onRetry: () => ref.invalidate(payslipsProvider),
          builder: (data) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (data.latest == null)
                const EmptyView(
                  'Belum ada slip upah yang dikunci.',
                  icon: Icons.receipt_long_outlined,
                )
              else
                _LatestCard(slip: data.latest!, hidden: hidden),
              const SectionHeader('Riwayat Slip Upah'),
              if (data.items.isNotEmpty)
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < data.items.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        _SlipRow(slip: data.items[i], hidden: hidden),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              InfoBanner(
                'Slip upah muncul setelah Daftar Upah periode dikunci Superadmin. '
                '${data.draftNote ?? ''}',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Teks nominal; diganti titik-titik bila disembunyikan.
String money(num value, bool hidden) => hidden ? 'Rp••••••' : Fmt.rupiah(value);

/// Kartu hijau "Upah Diterima" periode terbaru.
class _LatestCard extends ConsumerWidget {
  const _LatestCard({required this.slip, required this.hidden});

  final Payslip slip;
  final bool hidden;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const light = Color(0xFFC8EBD4);
    return DarkSurface(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.headerBottom, AppColors.headerTop],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Upah Diterima · ${slip.periodLabel}',
                    style: AppText.custom(13, FontWeight.w500, light),
                  ),
                ),
                GestureDetector(
                  onTap: () => ref.read(hideAmountProvider.notifier).toggle(),
                  child: Icon(
                    hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              money(slip.netPay, hidden),
              style: AppText.display(34, Colors.white),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (slip.isLocked)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Dikunci',
                      style: AppText.custom(11, FontWeight.w600, Colors.white),
                    ),
                  ),
                const SizedBox(width: 8),
                Text(
                  '${slip.bankName} ${slip.bankAccountMasked}',
                  style: AppText.custom(12, FontWeight.w500, light),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _amount(
                      'Upah & Tunjangan',
                      money(slip.grossPay, hidden),
                      Colors.white,
                    ),
                  ),
                  Expanded(
                    child: _amount(
                      'Jumlah Potongan',
                      hidden
                          ? 'Rp••••••'
                          : '−${Fmt.rupiah(slip.totalDeductions)}',
                      const Color(0xFFFDBA74),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 46,
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryDark,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: AppText.custom(15, FontWeight.w600),
                ),
                onPressed: () => context.push('/payslips/${slip.period}'),
                child: const Text('Lihat Slip Upah'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _amount(String label, String value, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: AppText.custom(11, FontWeight.w500, const Color(0xFFC8EBD4)),
      ),
      const SizedBox(height: 4),
      Text(value, style: AppText.custom(15, FontWeight.w700, color)),
    ],
  );
}

/// Satu baris di "Riwayat Slip Upah".
class _SlipRow extends StatelessWidget {
  const _SlipRow({required this.slip, required this.hidden});

  final Payslip slip;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/payslips/${slip.period}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            const IconTile(icon: Icons.description_outlined, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    slip.periodLabel,
                    style: AppText.custom(14, FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${slip.scheme} · HKE ${slip.hke} · Hadir ${slip.presentDays}',
                    style: AppText.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              money(slip.netPay, hidden),
              style: AppText.custom(14, FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
