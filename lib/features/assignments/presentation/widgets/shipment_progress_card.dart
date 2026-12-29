import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/assignment.dart';
import '../../domain/entities/assignment_activity.dart';
import '../../domain/entities/movement.dart';
import 'assignment_stage_stepper.dart';

/// Displays overall shipment completion percentage across the 4 operational
/// checkpoints alongside active stage completion percentage based on armada
/// movement status, styled with Shipment's `#F5F6F8` tray + white inner card.
class ShipmentProgressCard extends StatelessWidget {
  const ShipmentProgressCard({
    super.key,
    required this.assignment,
    required this.selectedSequence,
    required this.currentStage,
    this.movements,
  });

  final Assignment assignment;
  final int selectedSequence;
  final AssignmentActivity currentStage;
  final List<Movement>? movements;

  static bool _isCompletedStatus(String status) {
    final normalized = status.toLowerCase().replaceAll('-', '_');
    return normalized == 'completed' ||
        normalized == 'selesai' ||
        normalized == 'delivered';
  }

  @override
  Widget build(BuildContext context) {
    final isShipmentCompleted = _isCompletedStatus(assignment.status);

    final stageTitle =
        selectedSequence >= 1 &&
            selectedSequence <= AssignmentStageStepper.stageTitles.length
        ? AssignmentStageStepper.stageTitles[selectedSequence - 1]
        : currentStage.title;
    final isStageCompleted =
        isShipmentCompleted || _isCompletedStatus(currentStage.status);

    final double stageRatio;
    final String stageSubtitle;
    if (isStageCompleted) {
      stageRatio = 1.0;
      if (movements != null && movements!.isNotEmpty) {
        stageSubtitle =
            '${movements!.length} dari ${movements!.length} armada selesai';
      } else {
        stageSubtitle = 'Tahap telah selesai';
      }
    } else if (movements == null) {
      stageRatio = 0.0;
      stageSubtitle = 'Memuat progres tahap...';
    } else if (movements!.isEmpty) {
      stageRatio = 0.0;
      stageSubtitle = 'Belum ada armada terdaftar';
    } else {
      final completedMovements = movements!
          .where((m) => _isCompletedStatus(m.status))
          .length;
      stageRatio = (completedMovements / movements!.length).clamp(0.0, 1.0);
      stageSubtitle =
          '$completedMovements dari ${movements!.length} armada selesai';
    }
    final stagePercent = (stageRatio * 100).round();
    final isCurrentStageDone = stagePercent == 100;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Progres Tahap $selectedSequence ($stageTitle)',
                  style: AppTypography.titleSmall.copyWith(
                    fontSize: 14,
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
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isCurrentStageDone ? AppColors.primary : Colors.white,
                  borderRadius: AppRadius.borderPill,
                  border: isCurrentStageDone
                      ? null
                      : Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  '$stagePercent%',
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isCurrentStageDone
                        ? Colors.white
                        : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            stageSubtitle,
            style: AppTypography.bodySmall.copyWith(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: AppRadius.borderPill,
            child: LinearProgressIndicator(
              value: stageRatio,
              minHeight: 6,
              backgroundColor: const Color(0xFFF1F5F9),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
