import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/payroll_entities.dart';
import '../payroll_providers.dart';

/// Rincian slip upah satu periode (desain: "Upah - Slip Detail", PAY-03).
///
/// Isi: identitas & periode → PENDAPATAN → POTONGAN → Upah Diterima →
/// tombol unduh PDF. Semua angka dari server (PAY-05).
class PayslipDetailScreen extends ConsumerWidget {
  const PayslipDetailScreen({super.key, required this.period});

  /// Periode slip, format 2026-10.
  final String period;

  /// TODO(PAY-04): unduh PDF dari `slip.pdfUrl` ke folder privat aplikasi
  /// (path_provider + open_filex) setelah endpoint PDF tersedia.
  void _downloadPdf(BuildContext context) {
    showMessage(context, 'Unduh slip PDF menunggu endpoint dari server.', type: ToastType.info);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slip = ref.watch(payslipDetailProvider(period));

    return SubPage(
      title: 'Slip Upah',
      actions: [
        IconButton(
          icon: const Icon(Icons.download_outlined, color: AppColors.primary),
          onPressed: () => _downloadPdf(context),
        ),
      ],
      body: AsyncView(
        value: slip,
        onRetry: () => ref.invalidate(payslipDetailProvider(period)),
        builder: (s) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(s),
            _groupTitle('PENDAPATAN'),
            _lines(
              s.earnings,
              'Jml. Upah & Tunjangan',
              Fmt.rupiah(s.grossPay),
              AppColors.primary,
            ),
            _groupTitle('POTONGAN'),
            _lines(
              s.deductions,
              'Jumlah Potongan',
              '−${Fmt.rupiah(s.totalDeductions)}',
              AppColors.red,
            ),
            const SizedBox(height: 16),
            _netPay(s),
            const SizedBox(height: 16),
            AppButton(
              label: 'Unduh Slip (PDF)',
              icon: Icons.download_outlined,
              kind: ButtonKind.outline,
              onPressed: () => _downloadPdf(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(Payslip s) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Periode ${s.periodLabel}',
                  style: AppText.custom(18, FontWeight.w700),
                ),
              ),
              if (s.isLocked) const StatusPill('Dikunci'),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${s.employeeName ?? ''} · No. Reg ${s.registrationNumber ?? '-'}',
            style: AppText.small,
          ),
          Text(
            '${s.positionName ?? ''} · ${s.subUnitName ?? ''}',
            style: AppText.small,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _chip(s.scheme),
              _chip('HKE ${s.hke} hari'),
              _chip('Absen ${s.presentDays} hari'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.surfaceSunken,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: AppText.custom(11, FontWeight.w500, AppColors.textMuted),
    ),
  );

  Widget _groupTitle(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
    child: Text(
      text,
      style: AppText.custom(11, FontWeight.w700, AppColors.textSubtle),
    ),
  );

  /// Kartu daftar baris + baris total.
  Widget _lines(
    List<PayLine> lines,
    String totalLabel,
    String totalValue,
    Color totalColor,
  ) {
    return AppCard(
      child: Column(
        children: [
          for (final l in lines) InfoRow(l.label, Fmt.rupiah(l.amount)),
          const Divider(height: 16),
          InfoRow(
            totalLabel,
            totalValue,
            valueWidget: Text(
              totalValue,
              style: AppText.custom(15, FontWeight.w700, totalColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _netPay(Payslip s) {
    return DarkSurface(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.primaryDark],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Upah Diterima',
              style: AppText.custom(13, FontWeight.w500, Colors.white70),
            ),
            const SizedBox(height: 6),
            Text(
              Fmt.rupiah(s.netPay),
              style: AppText.display(30, Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              'Ditransfer ke ${s.bankName} ${s.bankAccountMasked} a.n. ${s.bankHolder}',
              style: AppText.custom(12, FontWeight.w500, Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
