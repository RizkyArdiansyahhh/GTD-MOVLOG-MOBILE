import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/assignment_activity.dart';

/// Clean, minimal, professional 4-stage operational checkpoint progress indicator.
///
/// Follows GTD-MOVLOG visual direction: dark navy and white only, with no yellow accents.
/// Fits all 4 checkpoints horizontally with recognizable semantic icons and clear progress lines.
class AssignmentStageStepper extends StatelessWidget {
  const AssignmentStageStepper({
    super.key,
    required this.stages,
    required this.selectedSequence,
    required this.onStageSelected,
  });

  final List<AssignmentActivity> stages;
  final int selectedSequence;
  final ValueChanged<int> onStageSelected;

  static const List<String> stageTitles = [
    'Kapal',
    'Tongkang',
    'Pelabuhan',
    'Site',
  ];

  static const List<String> stageSubtitles = [
    'STS',
    'Pelindo',
    'Trucking',
    'POD',
  ];

  static const List<IconData> stageIcons = [
    Icons.directions_boat_rounded,
    Icons.anchor_rounded,
    Icons.local_shipping_rounded,
    Icons.location_on_rounded,
  ];

  bool _isCompleted(AssignmentActivity activity) {
    final s = activity.status.toLowerCase();
    return s == 'completed' || s == 'selesai' || s == 'delivered';
  }

  bool _isInProgress(AssignmentActivity activity) {
    final s = activity.status.toLowerCase();
    return s == 'in_progress' ||
        s == 'active' ||
        s == 'in-progress' ||
        s == 'inprogress';
  }

  AssignmentActivity _getActivityForSequence(int seq, int index) {
    return stages.firstWhere(
      (a) => (a.checkpointSequence ?? 0) == seq,
      orElse: () {
        if (index < stages.length) {
          return stages[index];
        }
        return AssignmentActivity(
          id: '',
          type: seq <= 2 ? 'tongkang' : 'truck',
          title: stageTitles[index],
          quantityText: '',
          estimatedTime: '',
          status: seq == 1 ? 'in_progress' : 'pending',
          canReport: false,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Pre-calculate activities and completion status for the 4 stages
    final stageActivities = List.generate(
      4,
      (i) => _getActivityForSequence(i + 1, i),
    );
    final stageCompleted = List.generate(
      4,
      (i) => _isCompleted(stageActivities[i]),
    );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(4, (index) {
          final seq = index + 1;
          final isSelected = seq == selectedSequence;
          final activity = stageActivities[index];
          final isCompleted = stageCompleted[index];
          final isActive = _isInProgress(activity);
          final icon = stageIcons[index];

          // Connector lines:
          // Left connector exists for index > 0 and is active if the previous stage is completed
          final isLeftLineActive = index > 0 && stageCompleted[index - 1];
          // Right connector exists for index < 3 and is active if this stage is completed
          final isRightLineActive = index < 3 && isCompleted;

          return Expanded(
            child: InkWell(
              onTap: () => onStageSelected(seq),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Horizontal indicator row (Left line + Circle + Right line)
                    Row(
                      children: [
                        // Left connector segment
                        Expanded(
                          child: index == 0
                              ? const SizedBox.shrink()
                              : Container(
                                  height: 2.0,
                                  color: isLeftLineActive
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                        ),

                        // Center circular indicator (36x36 px)
                        _buildIndicatorCircle(
                          icon: icon,
                          isCompleted: isCompleted,
                          isActive: isActive,
                        ),

                        // Right connector segment
                        Expanded(
                          child: index == 3
                              ? const SizedBox.shrink()
                              : Container(
                                  height: 2.0,
                                  color: isRightLineActive
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // Stage Title
                    Text(
                      stageTitles[index],
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.headlineMedium.copyWith(
                        fontSize: 13,
                        fontWeight: (isSelected || isActive)
                            ? FontWeight.w700
                            : (isCompleted ? FontWeight.w600 : FontWeight.w500),
                        color: (isSelected || isActive || isCompleted)
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 2),

                    // Stage Subtitle
                    Text(
                      stageSubtitles[index],
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 11,
                        fontWeight: (isSelected || isActive)
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: (isSelected || isActive)
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildIndicatorCircle({
    required IconData icon,
    required bool isCompleted,
    required bool isActive,
  }) {
    const double circleSize = 36.0;

    // Completed checkpoint: solid dark navy circle with white icon
    if (isCompleted) {
      return Container(
        key: const ValueKey('checkpoint_circle_completed'),
        width: circleSize,
        height: circleSize,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 18, color: Colors.white),
      );
    }

    // Active / in-progress checkpoint: solid dark navy circle with white icon (no double outline)
    if (isActive) {
      return Container(
        key: const ValueKey('checkpoint_circle_active'),
        width: circleSize,
        height: circleSize,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 18, color: Colors.white),
      );
    }

    // Upcoming checkpoint: white circle with subtle gray outline and muted gray icon
    return Container(
      key: const ValueKey('checkpoint_circle_upcoming'),
      width: circleSize,
      height: circleSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 18, color: AppColors.textSecondary),
    );
  }
}
