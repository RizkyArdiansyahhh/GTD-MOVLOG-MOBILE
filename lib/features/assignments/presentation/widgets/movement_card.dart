import 'package:flutter/material.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../reports/domain/entities/template_snapshot.dart';
import '../../domain/entities/movement.dart';

/// Clean Gojek-style fleet card (Tongkang or Truck) in Shipment Detail.
///
/// The entire card is tappable with zero bulky text buttons:
/// - Left: rounded-square container with crisp Truck/Tongkang icon
/// - Middle: armada name + compact status pill + concise metadata line
/// - Right: subtle delete icon (when eligible) and clean chevron/lock indicator
class MovementCard extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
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
        ? const Color(0xFFF1F5F9)
        : (isInProgress ? AppColors.primarySoft : const Color(0xFFF8FAFC));
    final badgeFg = isCompleted
        ? AppColors.textSecondary
        : (isInProgress ? AppColors.primary : AppColors.textMuted);

    final allocQty = movement.allocatedQuantity;
    final unitLabel = (unit?.trim().isNotEmpty ?? false) ? unit!.trim() : 'Ton';
    final allocSuffix = (allocQty != null && allocQty > 0)
        ? ' • Alokasi ${allocQty % 1 == 0 ? allocQty.toInt() : allocQty.toStringAsFixed(1)} $unitLabel'
        : '';

    final subtitleText =
        parentMovementName != null && parentMovementName!.isNotEmpty
        ? 'Asal: $parentMovementName$allocSuffix'
        : '${isCompleted ? "Semua laporan selesai" : "Ketuk untuk isi laporan"}$allocSuffix';

    return Container(
      decoration: BoxDecoration(
        color: isDisabled ? const Color(0xFFF8FAFC) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: isDisabled
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: isDisabled ? null : (onCardTapped ?? onReportPressed),
          borderRadius: BorderRadius.circular(16),
          child: Opacity(
            opacity: isDisabled ? 0.6 : 1.0,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  // Left soft rounded-square icon avatar
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: AppAssetIcon(
                      assetPath: isTruck
                          ? AppAssets.truckIconPath
                          : AppAssets.bargeIconPath,
                      size: 40,
                      cacheWidth: 144,
                      fallbackIcon: isTruck ? AppIcons.truck : AppIcons.vessel,
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Middle: Armada Name + Compact Status Pill + Metadata
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                movement.movementName,
                                style: AppTypography.titleMedium.copyWith(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: AppRadius.borderPill,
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
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitleText,
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                  Icon(
                    isDisabled ? AppIcons.lock : Icons.chevron_right_rounded,
                    size: isDisabled ? 18 : 22,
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
