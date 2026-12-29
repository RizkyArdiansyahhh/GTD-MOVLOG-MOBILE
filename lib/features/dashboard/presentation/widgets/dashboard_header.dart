import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/network/connectivity/connectivity_providers.dart';
import '../../../../core/network/connectivity/connectivity_status.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Minimal fixed Dashboard header keeping only the connectivity status pill
/// on the top-right so the hero illustration stays unobstructed.
class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({
    super.key,
    required this.userName,
    this.role,
    required this.onProfileTap,
    required this.onSyncTap,
    this.onNotificationTap,
    this.hasUnreadNotifications = false,
    this.unreadNotificationCount = 0,
  });

  final String userName;
  final String? role;
  final VoidCallback onProfileTap;
  final VoidCallback onSyncTap;
  final VoidCallback? onNotificationTap;
  final bool hasUnreadNotifications;
  final int unreadNotificationCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectivity = ref.watch(connectivityStatusProvider);

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _ConnectionStatusPill(
                connectivity: connectivity,
                onTap: onSyncTap,
              ),
              if (onNotificationTap != null) ...[
                const SizedBox(width: 8),
                _NotificationBellButton(
                  onTap: onNotificationTap!,
                  hasUnread:
                      hasUnreadNotifications || unreadNotificationCount > 0,
                  unreadCount: unreadNotificationCount,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ConnectionStatusPill extends StatelessWidget {
  const _ConnectionStatusPill({
    required this.connectivity,
    required this.onTap,
  });

  final ConnectivityStatus connectivity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isOffline = connectivity == ConnectivityStatus.offline;
    final label = isOffline ? 'Offline' : 'Online';
    final dotColor = isOffline ? AppColors.textMuted : AppColors.statusSuccess;

    return Material(
      color: AppColors.primary,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.borderPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.borderPill,
        splashColor: Colors.white.withValues(alpha: 0.12),
        highlightColor: Colors.white.withValues(alpha: 0.06),
        child: Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dotColor,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationBellButton extends StatelessWidget {
  const _NotificationBellButton({
    required this.onTap,
    this.hasUnread = false,
    this.unreadCount = 0,
  });

  final VoidCallback onTap;
  final bool hasUnread;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final badgeLabel = unreadCount > 99 ? '99+' : '$unreadCount';

    return Material(
      color: Colors.white.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          alignment: Alignment.center,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const HugeIcon(
                icon: HugeIcons.strokeRoundedNotification01,
                size: 17,
                color: AppColors.primary,
                strokeWidth: 2.0,
              ),
              if (unreadCount > 0)
                Positioned(
                  top: -6,
                  right: -8,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.statusError,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      badgeLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                  ),
                )
              else if (hasUnread)
                Positioned(
                  top: -1,
                  right: -1,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.statusError,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
