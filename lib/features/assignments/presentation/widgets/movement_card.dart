import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_card.dart';
import '../../../reports/domain/entities/template_snapshot.dart';
import '../../domain/entities/movement.dart';

/// Ultra-clean presentation card for an armada (Movement) in the Shipment Detail screen.
/// Displays armada identity, lineage, status, and direct action to open the report form.
class MovementCard extends StatelessWidget {
  const MovementCard({
    super.key,
    required this.movement,
    required this.sequence,
    this.template,
    this.parentMovementName,
    required this.onReportPressed,
    this.onCardTapped,
  });

  final Movement movement;
  final int sequence;
  final TemplateSnapshot? template;
  final String? parentMovementName;
  final VoidCallback onReportPressed;
  final VoidCallback? onCardTapped;

  @override
  Widget build(BuildContext context) {
    final isCompleted = movement.status == 'completed';
    final isInProgress = movement.status == 'in_progress';
    final isTruck = movement.movementType.toUpperCase() == 'TRUCK';

    return GtdCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      borderColor: isInProgress
          ? AppColors.primary.withValues(alpha: 0.25)
          : AppColors.border,
      child: InkWell(
        onTap: onCardTapped ?? onReportPressed,
        borderRadius: AppRadius.borderSm,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Armada Identity & Status Badge (Clean, scannable, no large repetitive icon)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        movement.movementName,
                        style: AppTypography.headlineMedium.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            isCompleted
                                ? Icons.check_circle_outline_rounded
                                : (isTruck
                                      ? Icons.local_shipping_outlined
                                      : Icons.directions_boat_outlined),
                            size: 13.5,
                            color: isCompleted
                                ? AppColors.statusSuccess
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              parentMovementName != null &&
                                      parentMovementName!.isNotEmpty
                                  ? '${isTruck ? "Truk" : "Tongkang"} • Asal: $parentMovementName'
                                  : (isTruck
                                        ? 'Armada Truk Darat'
                                        : 'Armada Tongkang / LCT'),
                              style: AppTypography.bodyMedium.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? AppColors.statusSuccess.withValues(alpha: 0.1)
                        : (isInProgress
                              ? AppColors.secondaryVariant.withValues(
                                  alpha: 0.15,
                                )
                              : AppColors.background),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: isCompleted
                          ? AppColors.statusSuccess.withValues(alpha: 0.3)
                          : (isInProgress
                                ? AppColors.secondaryVariant.withValues(
                                    alpha: 0.4,
                                  )
                                : AppColors.border),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    isCompleted
                        ? 'Selesai'
                        : (isInProgress ? 'Dalam Proses' : 'Belum Lapor'),
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: isCompleted
                          ? AppColors.statusSuccess
                          : (isInProgress
                                ? AppColors.secondaryVariant
                                : AppColors.textSecondary),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),

            // Row 2: Task-report count & Refined, compact primary action button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.assignment_outlined,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isCompleted ? 'Semua laporan selesai' : '5 laporan tugas',
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                ElevatedButton(
                  onPressed: onReportPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isCompleted
                        ? AppColors.surface
                        : AppColors.primary,
                    foregroundColor: isCompleted
                        ? AppColors.textPrimary
                        : Colors.white,
                    elevation: 0,
                    side: BorderSide(
                      color: isCompleted ? AppColors.border : AppColors.primary,
                      width: 1.0,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                    minimumSize: const Size(0, 32),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isCompleted ? 'Lihat Laporan' : 'Buka Task Laporan',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        isCompleted
                            ? Icons.arrow_forward_ios_rounded
                            : Icons.arrow_forward_rounded,
                        size: 12,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
