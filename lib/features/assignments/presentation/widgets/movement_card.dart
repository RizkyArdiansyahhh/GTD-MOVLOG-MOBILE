import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../reports/domain/entities/template_snapshot.dart';
import '../../domain/entities/movement.dart';

/// Clean fleet card (Tongkang or Truck) in Shipment Detail.
///
/// The entire card is tappable with zero bulky text buttons:
/// - Left: rounded-square container with crisp Truck/Tongkang icon
/// - Middle: armada name + concise metadata line + clean status pill
/// - Right: subtle delete icon (when eligible) and clean chevron/lock indicator
class MovementCard extends ConsumerWidget {
  const MovementCard({
    super.key,
    required this.movement,
    required this.sequence,
    this.template,
    this.parentMovementName,
    required this.onReportPressed,
    this.onCardTapped,
    this.onDeletePressed,
    this.isDisabled = false,
    this.unit,
    this.manifestSummary,
  });

  final Movement movement;
  final int sequence;
  final TemplateSnapshot? template;
  final String? parentMovementName;
  final VoidCallback onReportPressed;
  final VoidCallback? onCardTapped;
  final VoidCallback? onDeletePressed;
  final bool isDisabled;
  final String? unit;
  final String? manifestSummary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCompleted = movement.status == 'completed';
    final isInProgress = movement.status == 'in_progress';
    final typeUpper = movement.movementType.toUpperCase();
    final isTruck =
        typeUpper == 'TRUCK' ||
        typeUpper == 'HAULING' ||
        (sequence >= 3 && typeUpper != 'TONGKANG' && typeUpper != 'TRANSFER');

    final badgeLabel = isCompleted
        ? 'Selesai'
        : (isInProgress ? 'Dalam Proses' : 'Belum Lapor');
    final badgeBg = isCompleted
        ? AppColors.primary
        : (isInProgress ? AppColors.secondarySoft : Colors.white);
    final badgeFg = isCompleted
        ? Colors.white
        : (isInProgress ? AppColors.statusWarning : AppColors.textSecondary);
    final badgeBorder = isCompleted
        ? null
        : Border.all(
            color: isInProgress
                ? AppColors.secondary.withValues(alpha: 0.55)
                : AppColors.border,
          );

    String fmtQty(double v) =>
        v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

    final allocQty = movement.allocatedQuantity;
    final movedQty = movement.movedQuantity ?? 0;
    final unitLabel = (unit?.trim().isNotEmpty ?? false) ? unit!.trim() : 'Ton';
    final hasAlloc = allocQty != null && allocQty > 0;

    final String? qtySummary;
    if (hasAlloc) {
      qtySummary = movedQty > 0
          ? 'Realisasi ${fmtQty(movedQty)} dari ${fmtQty(allocQty)} $unitLabel'
          : 'Alokasi ${fmtQty(allocQty)} $unitLabel';
    } else {
      qtySummary = movedQty > 0
          ? 'Realisasi ${fmtQty(movedQty)} $unitLabel'
          : null;
    }

    final String subtitleText;
    if (isCompleted) {
      subtitleText = qtySummary != null
          ? 'Semua laporan selesai • $qtySummary'
          : 'Semua laporan selesai';
    } else if (manifestSummary != null && manifestSummary!.isNotEmpty) {
      subtitleText = manifestSummary!;
    } else if (parentMovementName != null && parentMovementName!.isNotEmpty) {
      subtitleText = qtySummary != null
          ? '$parentMovementName • $qtySummary'
          : parentMovementName!;
    } else {
      subtitleText = qtySummary ?? 'Siap dilaporkan';
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1.0),
        boxShadow: isDisabled
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: isDisabled ? null : (onCardTapped ?? onReportPressed),
          borderRadius: BorderRadius.circular(18),
          child: Opacity(
            opacity: isDisabled ? 0.55 : 1.0,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  // Left: Fleet illustration on clean white surface
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    alignment: Alignment.center,
                    child: AppAssetIcon(
                      assetPath: isTruck
                          ? AppAssets.truckIconPath
                          : AppAssets.bargeIconPath,
                      size: 44,
                      cacheWidth: 168,
                      fallbackIcon: isTruck
                          ? AppIcons.truck
                          : AppIcons.vessel,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Middle: Armada Name + Metadata + Status Pill
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          movement.movementName,
                          style: AppTypography.titleMedium.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitleText,
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 7),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: AppRadius.borderPill,
                                border: badgeBorder,
                              ),
                              child: Text(
                                badgeLabel,
                                style: AppTypography.labelSmall.copyWith(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: badgeFg,
                                ),
                              ),
                            ),
                            if (isCompleted) ...[
                              const SizedBox(width: 8),
                              Text(
                                '100%',
                                style: AppTypography.labelSmall.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Right: Subtle Delete Icon (optional) + Chevron / Lock
                  if (onDeletePressed != null &&
                      !isDisabled &&
                      !isCompleted) ...[
                    Tooltip(
                      message: 'Hapus armada',
                      child: InkWell(
                        onTap: onDeletePressed,
                        borderRadius: BorderRadius.circular(10),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedDelete02,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                  HugeIcon(
                    icon: isDisabled
                        ? HugeIcons.strokeRoundedLockPassword
                        : HugeIcons.strokeRoundedArrowRight01,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
