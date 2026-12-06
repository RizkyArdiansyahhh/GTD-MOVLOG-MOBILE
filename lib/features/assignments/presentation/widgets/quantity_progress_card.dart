import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';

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

class QuantityProgressCard extends StatelessWidget {
  const QuantityProgressCard({
    super.key,
    required this.totalQuantity,
    required this.reportedQuantity,
    this.unit = 'Ton',
    this.trucks = const [],
    this.isWaterborne = false,
  });

  final double totalQuantity;
  final double reportedQuantity;
  final String unit;
  final List<QuantityTruckProgressItem> trucks;
  final bool isWaterborne;

  @override
  Widget build(BuildContext context) {
    final progress = totalQuantity > 0
        ? (reportedQuantity / totalQuantity).clamp(0.0, 1.0)
        : 0.0;
    final percentage = (progress * 100).toInt();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5F6F8),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'PROGRESS MUATAN (TONNAGE)',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.statusSuccessSoft,
                    borderRadius: AppRadius.borderPill,
                  ),
                  child: Text(
                    '$percentage%',
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      color: AppColors.statusSuccessDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Metric Display
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      reportedQuantity.toStringAsFixed(1),
                      style: AppTypography.displayLarge.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '/ ${totalQuantity.toStringAsFixed(1)} $unit',
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Tersisa ${(totalQuantity - reportedQuantity).clamp(0, totalQuantity).toStringAsFixed(1)} $unit',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: AppColors.surfaceMuted,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.statusSuccess,
                    ),
                  ),
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: AppColors.borderSubtle),
                ),

                if (trucks.isEmpty) ...[
                  Text(
                    isWaterborne
                        ? 'Belum ada tongkang yang terdaftar'
                        : 'Belum ada armada truk yang terdaftar',
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ] else ...[
                  for (int i = 0; i < trucks.length; i++) ...[
                    if (i > 0) const SizedBox(height: 6),
                    _buildTruckProgressRow(
                      truckName: trucks[i].truckName,
                      tonnage: trucks[i].tonnage,
                      percent: totalQuantity > 0
                          ? ((trucks[i].tonnage / totalQuantity) * 100).toInt()
                          : 0,
                      isReported: trucks[i].isReported,
                    ),
                  ],
                ],
              ],
            ),
          ),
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
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isReported ? AppColors.statusSuccess : AppColors.border,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            truckName,
            style: AppTypography.bodyMedium.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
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
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isReported ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
