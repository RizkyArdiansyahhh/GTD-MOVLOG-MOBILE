import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/recent_activity.dart';

/// Shipment-matched `#F5F6F8` soft pill rows directly on the white canvas,
/// echoing [MovementCard] with clean white dot indicators, white status pills,
/// and subtle chevron affordance without heavy table borders.
class DashboardRecentTasksCard extends StatelessWidget {
  const DashboardRecentTasksCard({
    super.key,
    required this.activities,
    this.onSeeAllTap,
  });

  final List<RecentActivity> activities;
  final VoidCallback? onSeeAllTap;

  String _formatDetails(RecentActivity item) {
    final first = item.origin.trim();
    final second = item.destination.trim();
    if (first.isNotEmpty && second.isNotEmpty && first != second) {
      return '$first → $second';
    }
    return first.isNotEmpty ? first : second;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Penugasan Terbaru',
                style: AppTypography.titleSmall.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (onSeeAllTap != null)
                Material(
                  color: Colors.transparent,
                  borderRadius: AppRadius.borderPill,
                  child: InkWell(
                    onTap: onSeeAllTap,
                    borderRadius: AppRadius.borderPill,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Text(
                        'Lihat Semua',
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (activities.isEmpty)
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Belum Ada Penugasan',
                    style: AppTypography.titleMedium.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Penugasan yang aktif atau terbaru akan muncul di sini.',
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          _buildListRows(context),
      ],
    );
  }

  Widget _buildListRows(BuildContext context) {
    final displayItems = activities.take(4).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: displayItems.length,
        separatorBuilder: (context, index) => const Divider(
          height: 1,
          thickness: 1,
          indent: 16,
          endIndent: 16,
          color: Color(0xFFF1F5F9),
        ),
        itemBuilder: (context, index) {
          final item = displayItems[index];

          final normalized = item.status.toLowerCase().replaceAll('-', '_');
          final isDelivered =
              normalized.contains('deliver') ||
              normalized.contains('complete') ||
              normalized.contains('selesai');
          final isActive =
              normalized.contains('transit') ||
              normalized.contains('progress') ||
              normalized == 'active';

          final statusText = isDelivered
              ? 'Selesai'
              : isActive
              ? 'Aktif'
              : 'Menunggu';

          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => context.push('/assignments/${item.id}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: isDelivered
                                ? const Color(0xFFECFDF5)
                                : isActive
                                ? const Color(0xFFF0F9FF)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: HugeIcon(
                              icon: isDelivered
                                  ? HugeIcons.strokeRoundedCheckmarkCircle02
                                  : HugeIcons.strokeRoundedPackage,
                              size: 18,
                              strokeWidth: 1.9,
                              color: isDelivered
                                  ? const Color(0xFF059669)
                                  : isActive
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.waybillNumber,
                            style: AppTypography.titleSmall.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: (isActive || isDelivered)
                                ? AppColors.primary
                                : const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            statusText,
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: (isActive || isDelivered)
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          AppIcons.chevronRight,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                    if (item.origin.trim().isNotEmpty ||
                        item.destination.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.only(left: 46),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (item.origin.trim().isNotEmpty)
                              Text(
                                item.origin.trim(),
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            if (item.destination.trim().isNotEmpty &&
                                item.destination.trim() !=
                                    item.origin.trim()) ...[
                              const SizedBox(height: 2),
                              Text(
                                item.destination.trim(),
                                style: AppTypography.bodySmall.copyWith(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
