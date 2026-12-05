import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/packing_list_progress.dart';

/// Authoritative Packing List Progress Card rendered on every checkpoint (Step 1-4).
/// Replaces the legacy QuantityProgressCard with per-item breakdown, overall %
/// (single-unit sum or mixed-unit average), tolerance & >100% badges, and armada summary.
class PackingListProgressCard extends StatelessWidget {
  const PackingListProgressCard({
    super.key,
    required this.progress,
  });

  final PackingListProgress progress;

  String _fmtQty(double v, String measureType) {
    if (measureType == 'COUNT' || v % 1 == 0) {
      return v.toInt().toString();
    }
    return v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  String _fmtPct(double pct) {
    if (pct % 1 == 0) return '${pct.toInt()}%';
    return '${pct.toStringAsFixed(1)}%';
  }

  @override
  Widget build(BuildContext context) {
    final overall = progress.overall;
    final headerBadgeColor = overall.isOver100
        ? const Color(0xFFFEF2F2)
        : (overall.isWithinTolerance || overall.percentage >= 100
              ? const Color(0xFFF1F5F9)
              : AppColors.primarySoft);
    final headerBadgeText = overall.isOver100
        ? const Color(0xFFDC2626)
        : (overall.isWithinTolerance || overall.percentage >= 100
              ? AppColors.textPrimary
              : AppColors.primary);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Stage Progress + Overall Percentage
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PROGRES PACKING LIST • TAHAP ${progress.checkpointSequence}',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      progress.stageLabel,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: headerBadgeColor,
                  borderRadius: AppRadius.borderPill,
                ),
                child: Text(
                  overall.isWithinTolerance && overall.percentage < 100
                      ? '${_fmtPct(overall.percentage)} • Selesai (toleransi)'
                      : _fmtPct(overall.percentage),
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: headerBadgeText,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Overall linear bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (overall.percentage / 100.0).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: const Color(0xFFF1F5F9),
              valueColor: AlwaysStoppedAnimation<Color>(
                overall.isOver100
                    ? const Color(0xFFDC2626)
                    : AppColors.primary,
              ),
            ),
          ),

          if (progress.warnings.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    AppIcons.warning,
                    size: 16,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      progress.warnings.first.message,
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 11.5,
                        color: const Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Per-item Packing List Breakdown
          if (progress.items.isEmpty)
            Text(
              'Belum ada item packing list terdaftar untuk sesi ini.',
              style: AppTypography.bodySmall.copyWith(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            )
          else
            ...progress.items.map((item) => _buildItemRow(item)),

          // Compact Per-Armada Summary (when movements exist)
          if (progress.movements.isNotEmpty) ...[
            const Divider(height: 20, color: AppColors.borderSubtle),
            Text(
              'PROGRES PER ARMADA',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            ...progress.movements.map(_buildMovementRow),
          ],
        ],
      ),
    );
  }

  Widget _buildItemRow(PackingListProgressItem item) {
    final doneStr = _fmtQty(item.doneQuantity, item.measureType);
    final totalStr = _fmtQty(item.totalQuantity, item.measureType);
    final remStr = _fmtQty(item.remainingQuantity, item.measureType);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.itemName,
                  style: AppTypography.titleMedium.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _fmtPct(item.percentage),
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: item.isOver100
                      ? const Color(0xFFDC2626)
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Sudah: $doneStr / $totalStr ${item.unit}',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                'Sisa: $remStr ${item.unit}',
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          if (item.isWithinTolerance && item.percentage < 100) ...[
            const SizedBox(height: 4),
            Text(
              'Selesai (dalam toleransi)',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ] else if (item.isOver100) ...[
            const SizedBox(height: 4),
            Text(
              'Melebihi 100% dari total packing list',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFDC2626),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMovementRow(MovementProgressItem mov) {
    final isTruck = progress.checkpointSequence >= 3 ||
        mov.movementType.toUpperCase() == 'HAULING' ||
        mov.movementType.toUpperCase() == 'TRUCK';
    final repStr = _fmtQty(mov.reportedQuantity, progress.cargoType);

    String metricText;
    if (isTruck) {
      if (mov.parentAllocatedQuantity != null &&
          mov.parentProgressPercent != null) {
        final parentAllocStr =
            _fmtQty(mov.parentAllocatedQuantity!, progress.cargoType);
        final parentRepStr = _fmtQty(
          mov.parentTrucksReportedQuantity ?? mov.reportedQuantity,
          progress.cargoType,
        );
        metricText =
            '$repStr ${mov.unit} • Induk: $parentRepStr/$parentAllocStr (${_fmtPct(mov.parentProgressPercent!)})';
      } else {
        metricText = '$repStr ${mov.unit}';
      }
    } else {
      if (mov.allocatedQuantity != null && mov.progressPercent != null) {
        final allocStr = _fmtQty(mov.allocatedQuantity!, progress.cargoType);
        metricText =
            '$repStr / $allocStr ${mov.allocatedUnit} (${_fmtPct(mov.progressPercent!)})';
      } else {
        metricText = '$repStr ${mov.unit}';
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              mov.movementName,
              style: AppTypography.bodySmall.copyWith(
                fontSize: 12,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            metricText,
            style: AppTypography.labelSmall.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
