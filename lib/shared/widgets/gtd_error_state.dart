import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import 'gtd_button.dart';

/// Reusable presentation error state component for GTD Logistics App.
class GtdErrorState extends StatelessWidget {
  const GtdErrorState({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    this.icon,
    this.retryLabel = 'Try Again',
    this.onRetry,
  });

  final String title;
  final String message;
  final Widget? icon;
  final String retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppSpacing.paddingLg,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.statusErrorSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child:
                  icon ??
                  const Icon(
                    AppIcons.error,
                    size: AppIconSize.xl,
                    color: AppColors.statusError,
                  ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.titleLarge.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs2),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.lg),
              GtdButton(
                label: retryLabel,
                onPressed: onRetry,
                icon: const Icon(AppIcons.refresh, size: AppIconSize.action),
                width: 200,
                height: 44,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
