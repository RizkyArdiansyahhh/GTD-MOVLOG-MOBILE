import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/dashboard_summary.dart';

/// Clean minimalist 2-column metrics summary card.
class DashboardSummaryCard extends StatelessWidget {
  const DashboardSummaryCard({super.key, required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.borderMd,
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Column 1: Tugas Berjalan
          Expanded(
            child: Column(
              children: [
                Text(
                  '${summary.inTransitCount}',
                  style: AppTypography.displayLarge.copyWith(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.statusInTransit,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tugas Berjalan',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          Container(width: 1, height: 36, color: AppColors.border),

          // Column 2: Selesai Hari Ini
          Expanded(
            child: Column(
              children: [
                Text(
                  '${summary.deliveredTodayCount}',
                  style: AppTypography.displayLarge.copyWith(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.statusSuccess,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Selesai Hari Ini',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
