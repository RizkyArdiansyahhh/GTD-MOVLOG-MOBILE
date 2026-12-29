import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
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
    this.currentUserId,
    this.dimUnassignedStages = false,
  });

  final List<AssignmentActivity> stages;
  final int selectedSequence;
  final ValueChanged<int> onStageSelected;
  final String? currentUserId;
  final bool dimUnassignedStages;

  static const List<String> stageTitles = [
    'Kapal',
    'Pelabuhan',
    'Trucking',
    'Site',
  ];

  static const List<IconData> stageIcons = [
    AppIcons.ship,
    AppIcons.barge,
    AppIcons.truck,
    AppIcons.location,
  ];

  static const List<List<List<dynamic>>> stageHugeIcons = [
    HugeIcons.strokeRoundedCargoShip,
    HugeIcons.strokeRoundedAnchor,
    HugeIcons.strokeRoundedContainerTruck01,
    HugeIcons.strokeRoundedLocation01,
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
    final stageActivities = List.generate(
      4,
      (i) => _getActivityForSequence(i + 1, i),
    );
    final stageCompleted = List.generate(
      4,
      (i) => _isCompleted(stageActivities[i]),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(4, (index) {
          final seq = index + 1;
          final isSelected = seq == selectedSequence;
          final activity = stageActivities[index];
          final isCompleted = stageCompleted[index];
          final isActive = _isInProgress(activity);
          final isAssignedStage =
              !dimUnassignedStages || activity.isUserAssignedPic(currentUserId);
          final hugeIcon = stageHugeIcons[index];

          final isLeftLineActive =
              index > 0 && (stageCompleted[index - 1] || isCompleted || isActive);
          final isRightLineActive = index < 3 && (isCompleted || isActive);

          return Expanded(
            child: InkWell(
              onTap: () => onStageSelected(seq),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: index == 0
                              ? const SizedBox.shrink()
                              : Container(
                                  height: 2.5,
                                  color: isLeftLineActive
                                      ? AppColors.primary
                                      : const Color(0xFFE5E7EB),
                                ),
                        ),
                        Opacity(
                          opacity: isAssignedStage ? 1.0 : 0.38,
                          child: _buildIndicatorCircle(
                            hugeIcon: hugeIcon,
                            isCompleted: isCompleted,
                            isActive: isActive,
                            isSelected: isSelected,
                          ),
                        ),
                        Expanded(
                          child: index == 3
                              ? const SizedBox.shrink()
                              : Container(
                                  height: 2.5,
                                  color: isRightLineActive
                                      ? AppColors.primary
                                      : const Color(0xFFE5E7EB),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Opacity(
                      opacity: isAssignedStage ? 1.0 : 0.42,
                      child: Text(
                        stageTitles[index],
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineMedium.copyWith(
                          fontSize: 11.5,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : (isActive || isCompleted
                                    ? FontWeight.w600
                                    : FontWeight.w500),
                          color: isSelected
                              ? AppColors.primary
                              : ((isActive || isCompleted)
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 2.5,
                      width: isSelected ? 18 : 0,
                      decoration: BoxDecoration(
                        color: isAssignedStage
                            ? AppColors.primary
                            : AppColors.textMuted,
                        borderRadius: BorderRadius.circular(2),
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
    required List<List<dynamic>> hugeIcon,
    required bool isCompleted,
    required bool isActive,
    required bool isSelected,
  }) {
    const double circleSize = 32.0;

    if (isCompleted) {
      return Container(
        key: const ValueKey('checkpoint_circle_completed'),
        width: circleSize,
        height: circleSize,
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary,
        ),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.check_rounded,
            size: 17,
            color: Colors.white,
          ),
        ),
      );
    }

    if (isActive) {
      return Container(
        key: const ValueKey('checkpoint_circle_active'),
        width: circleSize,
        height: circleSize,
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.secondary,
        ),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 1.5),
          ),
          alignment: Alignment.center,
          child: HugeIcon(
            icon: hugeIcon,
            size: 14,
            strokeWidth: 2.2,
            color: AppColors.primary,
          ),
        ),
      );
    }

    return Container(
      key: const ValueKey('checkpoint_circle_upcoming'),
      width: circleSize,
      height: circleSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected ? AppColors.primarySoft : const Color(0xFFD1D5DB),
        border: isSelected
            ? Border.all(color: AppColors.primary, width: 1.5)
            : null,
      ),
      alignment: Alignment.center,
      child: HugeIcon(
        icon: hugeIcon,
        size: 15,
        strokeWidth: isSelected ? 2.0 : 1.7,
        color: isSelected ? AppColors.primary : Colors.white,
      ),
    );
  }
}
