import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../assignments/domain/entities/assignment.dart';
import '../../../assignments/domain/entities/assignment_activity.dart';
import '../../../assignments/presentation/providers/assignment_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/notification_deep_link.dart';
import '../providers/notification_providers.dart';

/// Clean editorial/memo-style Notification Detail Screen (`/notifications/:notificationId`).
/// Automatically marks unread notifications as read, shows concise live assignment context,
/// and provides a calm bottom action button for PICs to start working.
class NotificationDetailScreen extends ConsumerStatefulWidget {
  const NotificationDetailScreen({
    super.key,
    required this.notificationId,
    this.initialNotification,
  });

  final String notificationId;
  final AppNotification? initialNotification;

  @override
  ConsumerState<NotificationDetailScreen> createState() =>
      _NotificationDetailScreenState();
}

class _NotificationDetailScreenState
    extends ConsumerState<NotificationDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final item = _resolveNotification();
      if (item != null && item.isUnread) {
        ref.read(notificationInboxProvider.notifier).markAsRead(item.id);
      }
    });
  }

  AppNotification? _resolveNotification() {
    final inboxItems = ref.read(notificationInboxProvider).items;
    for (final item in inboxItems) {
      if (item.id == widget.notificationId) return item;
    }
    return widget.initialNotification;
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/notifications');
    }
  }

  @override
  Widget build(BuildContext context) {
    final inboxState = ref.watch(notificationInboxProvider);
    final authState = ref.watch(globalAuthProvider);
    final userRoles = authState.user?.roles ?? const <String>[];
    final currentUserId = authState.user?.id;

    AppNotification? notification = widget.initialNotification;
    for (final item in inboxState.items) {
      if (item.id == widget.notificationId) {
        notification = item;
        break;
      }
    }

    if (notification == null) {
      return Scaffold(
        backgroundColor: AppColors.surface,
        appBar: _buildAppBar(),
        body: Center(
          child: Padding(
            padding: AppSpacing.paddingLg,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.notifications_off_outlined,
                  size: 44,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Notifikasi tidak ditemukan',
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  onPressed: () => context.go('/notifications'),
                  child: const Text('Kembali ke Inbox'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isUnassigned =
        notification.category == NotificationCategory.unassigned;
    final canOpenAssignment =
        !isUnassigned &&
        NotificationDeepLinkResolver.canOpenAssignmentDetail(userRoles);
    final sessionId = notification.shippingSessionId;
    final hasSession = sessionId != null && sessionId.isNotEmpty;

    final AsyncValue<Assignment>? assignmentAsync =
        (canOpenAssignment && hasSession)
            ? ref.watch(assignmentDetailProvider(sessionId))
            : null;

    final bool isBlockedAccess =
        assignmentAsync?.maybeWhen(
          error: (err, _) =>
              err is ApiException &&
              (err.statusCode == 403 || err.statusCode == 404),
          orElse: () => false,
        ) ??
        false;

    final bool showActionBar =
        canOpenAssignment && hasSession && !isBlockedAccess;

    final targetRoute = NotificationDeepLinkResolver.resolveRoute(
      payload: notification.toPushPayload(),
      userRoles: userRoles,
      isAuthenticated: authState.isAuthenticated,
    );

    final ctaLabel = _resolveCtaLabel(notification);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          const Divider(height: 1, color: AppColors.borderSubtle),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildMemoEyebrow(notification),
                  const SizedBox(height: 10),
                  Text(
                    notification.title,
                    style: AppTypography.titleLarge.copyWith(
                      fontSize: 18,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Divider(height: 1, color: AppColors.borderSubtle),
                  const SizedBox(height: 22),
                  if (canOpenAssignment && hasSession && assignmentAsync != null)
                    _buildAssignmentSummary(
                      notification: notification,
                      assignmentAsync: assignmentAsync,
                      currentUserId: currentUserId,
                    )
                  else
                    _buildMinimalNote(notification),
                ],
              ),
            ),
          ),
          if (showActionBar)
            _buildBottomAction(
              label: ctaLabel,
              onPressed: () {
                if (targetRoute.startsWith('/login')) {
                  context.go(targetRoute);
                } else {
                  context.push(targetRoute);
                }
              },
            ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: AppColors.primary),
        onPressed: _handleBack,
      ),
      title: Text(
        'Detail Notifikasi',
        style: AppTypography.titleMedium.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildMemoEyebrow(AppNotification notification) {
    final parts = <String>[
      notification.shortHeading,
      if (notification.createdAtHuman != null) notification.createdAtHuman!,
    ];

    return Text(
      parts.join('  ·  '),
      style: AppTypography.labelSmall.copyWith(
        color: AppColors.textSecondary,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildAssignmentSummary({
    required AppNotification notification,
    required AsyncValue<Assignment> assignmentAsync,
    required String? currentUserId,
  }) {
    return assignmentAsync.when(
      loading: () => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Memuat ringkasan penugasan...',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      error: (err, _) {
        if (err is ApiException &&
            (err.statusCode == 403 || err.statusCode == 404)) {
          final isForbidden = err.statusCode == 403;
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isForbidden
                        ? 'Anda tidak punya akses ke sesi ini'
                        : 'Sesi tidak tersedia',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textBody,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return _buildMinimalNote(notification);
      },
      data: (assignment) {
        final routeText = _formatRoute(assignment);
        final relevantStages = _resolveRelevantStages(
          assignment: assignment,
          targetSequence: notification.checkpointSequence,
          currentUserId: currentUserId,
        );
        final statusLabel = _formatSessionStatus(assignment.status);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ringkasan Penugasan',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _KeyValueLine(
                    label: 'Nomor Sesi',
                    value: assignment.assignmentNumber,
                  ),
                  const SizedBox(height: 10),
                  _KeyValueLine(label: 'Status', value: statusLabel),
                  if (routeText.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _KeyValueLine(label: 'Rute', value: routeText),
                  ],
                  if (relevantStages.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    const SizedBox(height: 14),
                    Text(
                      notification.checkpointSequence != null
                          ? 'Tahap Terkait'
                          : 'Tahap Penugasan',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...relevantStages.map((stage) => _StageRow(stage: stage)),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMinimalNote(AppNotification notification) {
    if (notification.assignmentNo == null) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: _KeyValueLine(
        label: 'Nomor Sesi',
        value: notification.assignmentNo!,
      ),
    );
  }

  Widget _buildBottomAction({
    required String label,
    required VoidCallback onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              label,
              style: AppTypography.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _resolveCtaLabel(AppNotification notification) {
    if (notification.category == NotificationCategory.completed) {
      return 'Lihat Detail Penugasan';
    }
    if (notification.checkpointSequence != null &&
        notification.checkpointSequence! > 0) {
      return 'Kerjakan Tahap ${notification.checkpointSequence}';
    }
    return 'Buka Penugasan';
  }

  String _formatSessionStatus(String status) {
    final lower = status.toLowerCase().replaceAll('-', '_');
    if (lower == 'completed' || lower == 'delivered' || lower == 'selesai') {
      return 'Selesai';
    }
    return 'Berlangsung';
  }

  String _formatRoute(Assignment assignment) {
    final origin = assignment.origin?.trim() ?? '';
    final destination = assignment.destination?.trim() ?? '';
    if (origin.isNotEmpty && destination.isNotEmpty) {
      return '$origin → $destination';
    }
    if (origin.isNotEmpty) return origin;
    if (destination.isNotEmpty) return destination;
    return assignment.location.trim();
  }

  List<AssignmentActivity> _resolveRelevantStages({
    required Assignment assignment,
    required int? targetSequence,
    required String? currentUserId,
  }) {
    if (assignment.activities.isEmpty) return const [];

    if (targetSequence != null && targetSequence > 0) {
      final exact = assignment.activities
          .where((a) => a.checkpointSequence == targetSequence)
          .toList();
      if (exact.isNotEmpty) return exact;
    }

    if (currentUserId != null && currentUserId.isNotEmpty) {
      final mine = assignment.activities
          .where((a) => a.isUserAssignedPic(currentUserId))
          .toList();
      if (mine.isNotEmpty) return mine;
    }

    return assignment.activities.take(4).toList();
  }
}

class _KeyValueLine extends StatelessWidget {
  const _KeyValueLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({required this.stage});

  final AssignmentActivity stage;

  @override
  Widget build(BuildContext context) {
    final normalized = stage.status.toLowerCase();
    final isCompleted = normalized == 'completed';
    final isActive = normalized == 'in_progress' || normalized == 'active';

    final statusColor = isCompleted
        ? AppColors.statusSuccessDark
        : isActive
            ? AppColors.primary
            : AppColors.textMuted;

    final statusLabel = isCompleted
        ? 'Selesai'
        : isActive
            ? 'Aktif'
            : 'Menunggu';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: statusColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              stage.checkpointSequence != null
                  ? 'Tahap ${stage.checkpointSequence} · ${stage.title}'
                  : stage.title,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            statusLabel,
            style: AppTypography.labelSmall.copyWith(
              color: statusColor,
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
