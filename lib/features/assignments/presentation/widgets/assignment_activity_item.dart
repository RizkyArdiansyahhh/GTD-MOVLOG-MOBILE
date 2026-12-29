import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../domain/entities/assignment_activity.dart';

/// Presentation widget rendering an operational activity item within an assignment.
class AssignmentActivityItem extends StatelessWidget {
  const AssignmentActivityItem({
    super.key,
    required this.activity,
    required this.onReportPressed,
  });

  final AssignmentActivity activity;
  final VoidCallback onReportPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.paddingMd,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Activity Title / Vessel Name
          Row(
            children: [
              const Icon(
                AppIcons.ship,
                size: AppIconSize.card,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  activity.title,
                  style: AppTypography.headlineMedium.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // Operational Metadata (Quantity Tonnage & Estimated Time)
          Row(
            children: [
              // Quantity Tonnage
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      AppIcons.weight,
                      size: AppIconSize.status,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Quantity: ',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      activity.quantityText,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              // Estimated Time
              Row(
                children: [
                  const Icon(
                    AppIcons.pending,
                    size: AppIconSize.status,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    activity.estimatedTime,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          // Primary Action Button ("Lapor Unloading")
          if (activity.canReport)
            GtdButton(label: 'Lapor Unloading', onPressed: onReportPressed)
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 2),
              alignment: Alignment.center,
              child: Text(
                'Laporan Selesai',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.statusSuccess,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
