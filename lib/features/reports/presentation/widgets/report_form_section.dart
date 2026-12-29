import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_text_field.dart';

/// Presentation section widget rendering report date/time read-only field and notes input.
class ReportFormSection extends StatelessWidget {
  const ReportFormSection({
    super.key,
    required this.reportDate,
    required this.notesController,
    required this.enabled,
  });

  final String reportDate;
  final TextEditingController notesController;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // WAKTU LAPORAN Field
        Text('WAKTU LAPORAN', style: AppTypography.overline),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md - 2,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.borderXs,
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                AppIcons.calendar,
                size: 18,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                reportDate,
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),

        // CATATAN Field
        Text('CATATAN', style: AppTypography.overline),
        const SizedBox(height: AppSpacing.sm),
        GtdTextField(
          hint: 'Masukkan catatan tambahan...',
          controller: notesController,
          maxLines: 4,
          enabled: enabled,
        ),
      ],
    );
  }
}
