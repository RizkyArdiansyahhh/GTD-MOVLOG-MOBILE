import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_card.dart';
import '../models/mock_report_task.dart';

/// Clean, luxury presentation card for an individual granular report task/action
/// within a Movement (e.g. CIQP, Lashing, Quantity, etc.).
class ReportTaskItemCard extends StatelessWidget {
  const ReportTaskItemCard({
    super.key,
    required this.task,
    required this.onActionPressed,
  });

  final MockReportTask task;
  final VoidCallback onActionPressed;

  @override
  Widget build(BuildContext context) {
    final isCompleted = task.status == 'completed';
    final isDraft = task.status == 'draft';

    return GtdCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: isDraft
          ? AppColors.secondaryVariant.withValues(alpha: 0.35)
          : (isCompleted
              ? AppColors.statusSuccess.withValues(alpha: 0.3)
              : AppColors.border),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Icon + Title + Mandatory Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.statusSuccess.withValues(alpha: 0.12)
                      : (isDraft
                          ? AppColors.statusPending.withValues(alpha: 0.15)
                          : AppColors.primary.withValues(alpha: 0.07)),
                  borderRadius: AppRadius.borderSm,
                ),
                child: Icon(
                  task.icon,
                  size: 20,
                  color: isCompleted
                      ? AppColors.statusSuccess
                      : (isDraft ? AppColors.secondaryVariant : AppColors.primary),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            task.title,
                            style: AppTypography.headlineMedium.copyWith(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (task.mandatory) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.statusError.withValues(alpha: 0.12),
                              borderRadius: AppRadius.borderPill,
                            ),
                            child: Text(
                              'Wajib',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.statusError,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      task.description,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Optional: Assigned PIC or photo count indicator
          if (task.assignedPic != null || task.photos.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                if (task.assignedPic != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: AppRadius.borderSm,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.profile,
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'PIC: ${task.assignedPic}${task.picRole != null ? " (${task.picRole})" : ""}',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (task.photos.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.statusInTransit.withValues(alpha: 0.1),
                      borderRadius: AppRadius.borderSm,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.gallery,
                          size: 13,
                          color: AppColors.statusInTransit,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${task.photos.length} Foto',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.statusInTransit,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],

          const SizedBox(height: AppSpacing.sm + 2),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.sm),

          // Footer: Status Badge & Action Button [Lapor] / [Edit] / [Lihat]
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Status Badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: task.statusBackgroundColor,
                  borderRadius: AppRadius.borderPill,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: task.statusColor,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      task.statusLabel,
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: task.statusColor,
                      ),
                    ),
                  ],
                ),
              ),

              // Action Button [Lapor] / [Edit] / [Lihat]
              InkWell(
                onTap: onActionPressed,
                borderRadius: AppRadius.borderSm,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? AppColors.background
                        : (isDraft
                            ? AppColors.secondaryVariant
                            : AppColors.primary),
                    borderRadius: AppRadius.borderSm,
                    border: Border.all(
                      color: isCompleted
                          ? AppColors.border
                          : (isDraft
                              ? AppColors.secondaryVariant
                              : AppColors.primary),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        task.actionLabel,
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isCompleted
                              ? AppColors.textPrimary
                              : Colors.white,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        isCompleted
                            ? AppIcons.visibility
                            : AppIcons.arrowForward,
                        size: 13,
                        color: isCompleted
                            ? AppColors.textPrimary
                            : Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
