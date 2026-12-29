import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../models/sync_ui_state.dart';
import '../providers/sync_ui_providers.dart';

/// Reusable operational sync status banner styled as a crisp white card
/// with subtle hairline border and soft elevation so it reads cleanly over both
/// the top navy gradient and plain white canvases.
class SyncStatusBanner extends ConsumerWidget {
  const SyncStatusBanner({super.key, this.margin, this.onTap});

  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(syncUiStateProvider);
    final onRetry = ref.watch(manualSyncActionProvider);

    final visual = _getVisuals(state.badgeType);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9EEF5), width: 1),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceTray,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: state.isSyncing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.0,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.primary,
                              ),
                            ),
                          )
                        : Icon(
                            visual.icon,
                            size: 18,
                            color: visual.iconColor,
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        state.title,
                        style: AppTypography.titleSmall.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        state.subtitle,
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (state.isRetryEnabled) ...[
                  const SizedBox(width: AppSpacing.sm),
                  InkWell(
                    borderRadius: AppRadius.borderPill,
                    onTap: () async {
                      await onRetry();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: AppRadius.borderPill,
                      ),
                      child: Text(
                        'Retry',
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  _VisualTokens _getVisuals(SyncUiBadgeType type) {
    switch (type) {
      case SyncUiBadgeType.synced:
        return const _VisualTokens(
          icon: AppIcons.success,
          iconColor: AppColors.primary,
        );
      case SyncUiBadgeType.offline:
        return const _VisualTokens(
          icon: AppIcons.offline,
          iconColor: AppColors.textSecondary,
        );
      case SyncUiBadgeType.syncing:
        return const _VisualTokens(
          icon: AppIcons.sync,
          iconColor: AppColors.primary,
        );
      case SyncUiBadgeType.authRequired:
        return const _VisualTokens(
          icon: AppIcons.lock,
          iconColor: AppColors.statusWarning,
        );
      case SyncUiBadgeType.error:
        return const _VisualTokens(
          icon: AppIcons.error,
          iconColor: AppColors.statusErrorDark,
        );
      case SyncUiBadgeType.warning:
        return const _VisualTokens(
          icon: AppIcons.warning,
          iconColor: AppColors.statusWarning,
        );
    }
  }
}

class _VisualTokens {
  const _VisualTokens({required this.icon, required this.iconColor});

  final IconData icon;
  final Color iconColor;
}
