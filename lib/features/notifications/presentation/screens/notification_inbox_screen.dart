import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_error_state.dart';
import '../../../../shared/widgets/gtd_loading.dart';
import '../../domain/entities/app_notification.dart';
import '../providers/notification_providers.dart';

/// Clean minimalist In-app Notification Inbox (`/notifications`) with cursor pagination,
/// underline tabs (`Semua` / `Belum dibaca`), pull-to-refresh, icon mark-all-read action,
/// and email-style navigation to [NotificationDetailScreen] on tap.
class NotificationInboxScreen extends ConsumerStatefulWidget {
  const NotificationInboxScreen({super.key});

  @override
  ConsumerState<NotificationInboxScreen> createState() =>
      _NotificationInboxScreenState();
}

class _NotificationInboxScreenState
    extends ConsumerState<NotificationInboxScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(notificationInboxProvider.notifier).loadInitial();
    });
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 180) {
      ref.read(notificationInboxProvider.notifier).loadMore();
    }
  }

  void _onNotificationTap(AppNotification item) {
    if (!mounted) return;
    context.push('/notifications/${Uri.encodeComponent(item.id)}', extra: item);
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final inboxState = ref.watch(notificationInboxProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.primary),
          onPressed: _handleBack,
        ),
        title: Text(
          'Notifikasi',
          style: AppTypography.titleLarge.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (inboxState.unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: IconButton(
                tooltip: 'Tandai semua dibaca',
                onPressed: inboxState.isMarkingAllRead
                    ? null
                    : () => ref
                          .read(notificationInboxProvider.notifier)
                          .markAllAsRead(),
                icon: const Icon(
                  Icons.done_all_rounded,
                  size: 22,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterTabs(inboxState),
          Expanded(child: _buildBody(inboxState)),
        ],
      ),
    );
  }

  Widget _buildFilterTabs(NotificationInboxState state) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          _UnderlineTab(
            label: 'Semua',
            selected: !state.unreadOnly,
            onTap: () => ref
                .read(notificationInboxProvider.notifier)
                .setUnreadOnly(false),
          ),
          const SizedBox(width: AppSpacing.lg),
          _UnderlineTab(
            label: 'Belum dibaca',
            badgeCount: state.unreadCount,
            selected: state.unreadOnly,
            onTap: () => ref
                .read(notificationInboxProvider.notifier)
                .setUnreadOnly(true),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(NotificationInboxState state) {
    if (state.isLoading && state.items.isEmpty) {
      return const Center(
        child: GtdLoading(message: 'Memuat notifikasi...'),
      );
    }

    if (state.errorMessage != null && state.items.isEmpty) {
      return GtdErrorState(
        title: 'Gagal Memuat Notifikasi',
        message: state.errorMessage!,
        retryLabel: 'Coba Lagi',
        onRetry: () =>
            ref.read(notificationInboxProvider.notifier).loadInitial(),
      );
    }

    if (state.items.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () =>
            ref.read(notificationInboxProvider.notifier).loadInitial(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: 84,
          ),
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 48,
              color: AppColors.textMuted.withValues(alpha: 0.65),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              state.unreadOnly
                  ? 'Semua notifikasi sudah dibaca'
                  : 'Belum ada notifikasi',
              textAlign: TextAlign.center,
              style: AppTypography.titleMedium.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              state.unreadOnly
                  ? 'Notifikasi baru yang belum dibaca akan muncul di sini.'
                  : 'Pembaruan penugasan dan pengiriman akan muncul di sini.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () =>
          ref.read(notificationInboxProvider.notifier).loadInitial(),
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        itemCount: state.items.length + (state.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const Divider(
          height: 1,
          indent: 72,
          endIndent: 20,
          color: AppColors.borderSubtle,
        ),
        itemBuilder: (context, index) {
          if (index >= state.items.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Center(
                child: state.isLoadingMore
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : TextButton(
                        onPressed: () => ref
                            .read(notificationInboxProvider.notifier)
                            .loadMore(),
                        child: const Text('Muat lebih banyak'),
                      ),
              ),
            );
          }

          final item = state.items[index];
          return _CleanNotificationRow(
            item: item,
            onTap: () => _onNotificationTap(item),
          );
        },
      ),
    );
  }
}

class _UnderlineTab extends StatelessWidget {
  const _UnderlineTab({
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                color: selected ? AppColors.textPrimary : AppColors.textMuted,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            if (badgeCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CleanNotificationRow extends StatelessWidget {
  const _CleanNotificationRow({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  IconData _iconForCategory(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.assigned:
        return Icons.assignment_outlined;
      case NotificationCategory.unassigned:
        return Icons.person_remove_outlined;
      case NotificationCategory.updated:
        return Icons.local_shipping_outlined;
      case NotificationCategory.completed:
        return Icons.check_circle_outline_rounded;
      case NotificationCategory.created:
        return Icons.inbox_outlined;
      case NotificationCategory.general:
        return Icons.notifications_none_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUnread = item.isUnread;
    final showAssignmentSubline =
        item.assignmentNo != null &&
        !item.title.toLowerCase().contains(item.assignmentNo!.toLowerCase());

    return Material(
      color: isUnread ? AppColors.surfaceSubtle : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isUnread
                      ? AppColors.primarySoft
                      : AppColors.surfaceMuted,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  _iconForCategory(item.category),
                  size: 18,
                  color: isUnread ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (isUnread) ...[
                          Container(
                            width: 6.5,
                            height: 6.5,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                        Expanded(
                          child: Text(
                            item.shortHeading,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 14,
                              color: AppColors.textPrimary,
                              fontWeight: isUnread
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (item.createdAtHuman != null) ...[
                          const SizedBox(width: 10),
                          Text(
                            item.createdAtHuman!,
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 13.5,
                        color: isUnread
                            ? AppColors.textBody
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w400,
                        height: 1.45,
                      ),
                    ),
                    if (showAssignmentSubline) ...[
                      const SizedBox(height: 6),
                      Text(
                        item.assignmentNo!,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
