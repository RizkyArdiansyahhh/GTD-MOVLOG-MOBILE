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
    final stageDoneFlags = List<bool>.generate(4, (index) {
      final seq = index + 1;
      for (final activity in assignment.activities) {
        if ((activity.checkpointSequence ?? 0) == seq) {
          return _isCompletedStatus(activity.status);
        }
      }
      if (index < assignment.activities.length) {
        return _isCompletedStatus(assignment.activities[index].status);
      }
      return false;
    });

    final completedStages = isShipmentCompleted
        ? 4
        : stageDoneFlags.where((done) => done).length;
    final overallRatio = (completedStages / 4).clamp(0.0, 1.0);
    final overallPercent = (overallRatio * 100).round();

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

    final isOverallDone = overallPercent == 100;
    final isCurrentStageDone = stagePercent == 100;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceTray,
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
                  'PROGRES PENGIRIMAN',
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
                    color: isOverallDone
                        ? AppColors.statusSuccessSoft
                        : AppColors.primarySoft,
                    borderRadius: AppRadius.borderPill,
                  ),
                  child: Text(
                    '$overallPercent%',
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isOverallDone
                          ? AppColors.statusSuccessDark
                          : AppColors.primary,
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
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Keseluruhan Shipment',
                      style: AppTypography.titleSmall.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '$completedStages dari 4 tahap',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isOverallDone
                            ? AppColors.statusSuccessDark
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (int i = 0; i < 4; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.borderPill,
                            color: (isShipmentCompleted || stageDoneFlags[i])
                                ? (isOverallDone
                                      ? AppColors.statusSuccess
                                      : AppColors.primary)
                                : AppColors.surfaceMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.borderSubtle,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Progres Tahap $selectedSequence ($stageTitle)',
                        style: AppTypography.titleSmall.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$stagePercent%',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isCurrentStageDone
                            ? AppColors.statusSuccessDark
                            : AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  stageSubtitle,
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: AppRadius.borderPill,
                  child: LinearProgressIndicator(
                    value: stageRatio,
                    minHeight: 6,
                    backgroundColor: AppColors.surfaceMuted,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isCurrentStageDone
                          ? AppColors.statusSuccess
                          : AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

