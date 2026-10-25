import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_card.dart';

class QuantityTruckProgressItem {
  const QuantityTruckProgressItem({
    required this.truckName,
    required this.tonnage,
    required this.isReported,
  });

  final String truckName;
  final double tonnage;
  final bool isReported;
}

/// Presentation card displaying quantity-based trucking progress
/// (e.g. "65 Ton / 100 Ton - 65%") rather than simple truck unit counts.
class QuantityProgressCard extends StatelessWidget {
  const QuantityProgressCard({
    super.key,
    required this.totalQuantity,
    required this.reportedQuantity,
    this.unit = 'Ton',
    this.trucks = const [],
  });

  final double totalQuantity;
  final double reportedQuantity;
  final String unit;
  final List<QuantityTruckProgressItem> trucks;

  @override
  Widget build(BuildContext context) {
    final progress = totalQuantity > 0
        ? (reportedQuantity / totalQuantity).clamp(0.0, 1.0)
        : 0.0;
    final percentage = (progress * 100).toInt();

    return GtdCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.scale_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 2),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PROGRESS MUATAN (TONNAGE)',
                        style: AppTypography.labelSmall.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Akumulasi Pengiriman Truk',
                        style: AppTypography.headlineMedium.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              // Percentage Badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.statusSuccess.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.statusSuccess.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Text(
                  '$percentage%',
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: AppColors.statusSuccess,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md + 2),

          // Big Metric Display
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                reportedQuantity.toStringAsFixed(1),
                style: AppTypography.displayLarge.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '/ ${totalQuantity.toStringAsFixed(1)} $unit',
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Tersisa ${(totalQuantity - reportedQuantity).clamp(0, totalQuantity).toStringAsFixed(1)} $unit',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Linear Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: AppColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.statusSuccess,
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.sm + 2),

          // Breakdown per real truck rows
          Text(
            'Rincian per Armada Truk:',
            style: AppTypography.labelSmall.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),

          if (trucks.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Belum ada armada truk yang terdaftar',
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ] else ...[
            for (final truck in trucks)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _buildTruckProgressRow(
                  truckName: truck.truckName,
                  tonnage: truck.tonnage,
                  percent: totalQuantity > 0
                      ? ((truck.tonnage / totalQuantity) * 100).toInt()
                      : 0,
                  isReported: truck.isReported,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildTruckProgressRow({
    required String truckName,
    required double tonnage,
    required int percent,
    required bool isReported,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: isReported ? const Color(0xFFF8FAFC) : AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isReported
              ? AppColors.statusSuccess.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isReported
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 18,
            color: isReported ? AppColors.statusSuccess : AppColors.textSecondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              truckName,
              style: AppTypography.labelSmall.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            isReported
                ? '${tonnage.toStringAsFixed(1)} $unit ($percent%)'
                : 'Belum Selesai (${tonnage.toStringAsFixed(1)} $unit)',
            style: AppTypography.labelSmall.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isReported ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
