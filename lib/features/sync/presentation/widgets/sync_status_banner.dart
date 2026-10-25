import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../models/sync_ui_state.dart';
import '../providers/sync_ui_providers.dart';

/// Reusable operational sync status banner communicating network, outbox, and sync state.
class SyncStatusBanner extends ConsumerWidget {
  const SyncStatusBanner({super.key, this.margin});

  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(syncUiStateProvider);
    final onRetry = ref.watch(manualSyncActionProvider);

    final visual = _getVisuals(state.badgeType);

    return Container(
      margin: margin,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: visual.backgroundColor,
        borderRadius: AppRadius.borderMd,
        border: Border.all(color: visual.borderColor, width: 1.0),
      ),
      child: Row(
        children: [
          // Status Icon or Progress
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: visual.iconContainerColor,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: state.isSyncing
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          visual.accentColor,
                        ),
                      ),
                    )
                  : Icon(visual.icon, size: 18, color: visual.accentColor),
            ),
          ),
          const SizedBox(width: AppSpacing.sm + 4),

          // Status Content Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      state.title,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: visual.titleColor,
                      ),
                    ),
                    if (state.hasFailures &&
                        state.badgeType != SyncUiBadgeType.warning) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.statusError.withAlpha(30),
                          borderRadius: AppRadius.borderSm,
                        ),
                        child: Text(
                          '${state.failedCount} failed',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.statusError,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  state.subtitle,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    color: visual.subtitleColor,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Manual Retry Action Button
          if (state.isRetryEnabled) ...[
            const SizedBox(width: AppSpacing.sm),
            InkWell(
              borderRadius: AppRadius.borderSm,
              onTap: () async {
                await onRetry();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: visual.accentColor.withAlpha(20),
                  borderRadius: AppRadius.borderSm,
                  border: Border.all(
                    color: visual.accentColor.withAlpha(60),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.refresh_rounded,
                      size: 13,
                      color: visual.accentColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Retry',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: visual.accentColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  _VisualTokens _getVisuals(SyncUiBadgeType type) {
    switch (type) {
      case SyncUiBadgeType.synced:
        return const _VisualTokens(
          backgroundColor: Color(0xFFF0FDF4),
          borderColor: Color(0xFFBBF7D0),
          iconContainerColor: Color(0xFFDCFCE7),
          accentColor: Color(0xFF16A34A),
          titleColor: Color(0xFF14532D),
          subtitleColor: Color(0xFF15803D),
          icon: Icons.check_circle_rounded,
        );
      case SyncUiBadgeType.offline:
        return const _VisualTokens(
          backgroundColor: Color(0xFFF8FAFC),
          borderColor: AppColors.border,
          iconContainerColor: Color(0xFFE2E8F0),
          accentColor: AppColors.textSecondary,
          titleColor: AppColors.textPrimary,
          subtitleColor: AppColors.textSecondary,
          icon: Icons.cloud_off_rounded,
        );
      case SyncUiBadgeType.syncing:
        return const _VisualTokens(
          backgroundColor: Color(0xFFEFF6FF),
          borderColor: Color(0xFFBFDBFE),
          iconContainerColor: Color(0xFFDBEAFE),
          accentColor: AppColors.statusInTransit,
          titleColor: Color(0xFF1E3A8A),
          subtitleColor: Color(0xFF2563EB),
          icon: Icons.sync_rounded,
        );
      case SyncUiBadgeType.authRequired:
        return const _VisualTokens(
          backgroundColor: Color(0xFFFFFBEB),
          borderColor: Color(0xFFFDE68A),
          iconContainerColor: Color(0xFFFEF3C7),
          accentColor: Color(0xFFD97706),
          titleColor: Color(0xFF78350F),
          subtitleColor: Color(0xFFB45309),
          icon: Icons.lock_outline_rounded,
        );
      case SyncUiBadgeType.error:
        return const _VisualTokens(
          backgroundColor: Color(0xFFFEF2F2),
          borderColor: Color(0xFFFECACA),
          iconContainerColor: Color(0xFFFEE2E2),
          accentColor: AppColors.statusError,
          titleColor: Color(0xFF7F1D1D),
          subtitleColor: Color(0xFFB91C1C),
          icon: Icons.error_outline_rounded,
        );
      case SyncUiBadgeType.warning:
        return const _VisualTokens(
          backgroundColor: Color(0xFFFFFBEB),
          borderColor: Color(0xFFFDE68A),
          iconContainerColor: Color(0xFFFEF3C7),
          accentColor: Color(0xFFD97706),
          titleColor: Color(0xFF78350F),
          subtitleColor: Color(0xFFB45309),
          icon: Icons.warning_amber_rounded,
        );
    }
  }
}

class _VisualTokens {
  const _VisualTokens({
    required this.backgroundColor,
    required this.borderColor,
    required this.iconContainerColor,
    required this.accentColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.icon,
  });

  final Color backgroundColor;
  final Color borderColor;
  final Color iconContainerColor;
  final Color accentColor;
  final Color titleColor;
  final Color subtitleColor;
  final IconData icon;
}
