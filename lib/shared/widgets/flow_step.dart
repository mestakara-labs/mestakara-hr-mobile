import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Satu langkah bernomor dalam alur persetujuan.
///
/// Dipakai bersama oleh form izin & cuti (ApprovalFlowCard) dan detail
/// persetujuan atasan.
class FlowStep extends StatelessWidget {
  const FlowStep({
    super.key,
    required this.number,
    required this.title,
    required this.subtitle,
    this.active = false,
    this.activeColor = AppColors.primary,
    this.subtitleColor,
  });

  final int number;
  final String title;
  final String subtitle;
  final bool active;
  final Color activeColor;
  final Color? subtitleColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? activeColor : AppColors.primarySoft,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            style: AppText.custom(
              12,
              FontWeight.w700,
              active ? Colors.white : AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.bodyStrong),
              Text(
                subtitle,
                style: AppText.custom(
                  11,
                  FontWeight.w400,
                  subtitleColor ?? AppColors.textSubtle,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
