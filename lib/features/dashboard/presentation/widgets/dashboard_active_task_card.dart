import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_status_badge.dart';
import '../../../assignments/domain/entities/assignment.dart';
import '../../../assignments/domain/entities/assignment_activity.dart';

/// Pure crisp white Hero Card bridging the navy header fade into the white body,
/// pairing clean typography with an inset `#F5F6F8` Shipment checkpoint stepper.
class DashboardActiveTaskCard extends StatelessWidget {
  const DashboardActiveTaskCard({super.key, required this.assignment});

  final Assignment? assignment;

  String _resolveBadgeStatus(String status) {
    final normalized = status.toLowerCase().replaceAll('-', '_');
    if (normalized == 'completed' ||
        normalized == 'delivered' ||
        normalized == 'selesai') {
      return 'delivered';
    }
    if (normalized == 'pending') {
      return 'pending';
    }
    return 'in_transit';
  }

  String _resolveStatusLabel(String status) {
    final normalized = status.toLowerCase().replaceAll('-', '_');
    if (normalized == 'completed' ||
        normalized == 'delivered' ||
        normalized == 'selesai') {
      return 'Terkirim';
    }
    if (normalized == 'pending') {
      return 'Tertunda';
    }
    if (normalized == 'active') {
      return 'Aktif';
    }
    return 'Dalam perjalanan';
  }

  String _buildCompactMeta(Assignment item) {
    final cargo = item.cargoName?.trim();
    final primaryText = (cargo != null && cargo.isNotEmpty)
        ? cargo
        : item.title.trim();
    final location = item.location.trim();
    final customer = item.customerName?.trim();
    final place = (location.isNotEmpty)
        ? location
        : (customer != null && customer.isNotEmpty ? customer : '');

    if (primaryText.isNotEmpty &&
        place.isNotEmpty &&
        primaryText.toLowerCase() != place.toLowerCase()) {
      return '$primaryText • $place';
    }
    if (primaryText.isNotEmpty) return primaryText;
    if (place.isNotEmpty) return place;
    return 'Lokasi operasional';
  }

  _StageProgress? _resolveStageProgress(List<AssignmentActivity> activities) {
    if (activities.isEmpty) return null;

    var completedCount = 0;
    AssignmentActivity? currentActivity;

    for (final activity in activities) {
      final status = activity.status.toLowerCase().replaceAll('-', '_');
      if (status == 'completed' || status == 'selesai') {
        completedCount++;
      } else if (currentActivity == null &&
          (status == 'in_progress' || status == 'in_transit')) {
        currentActivity = activity;
      }
    }

    currentActivity ??= activities.firstWhere((a) {
      final st = a.status.toLowerCase().replaceAll('-', '_');
      return st != 'completed' && st != 'selesai';
    }, orElse: () => activities.last);

    final totalCount = activities.length;
    final ratio = totalCount > 0 ? completedCount / totalCount : 0.0;
    final stagePrefix = currentActivity.checkpointSequence != null
        ? 'Tahap ${currentActivity.checkpointSequence}'
        : 'Tahap';

    final label = completedCount == totalCount
        ? 'Semua tahap selesai'
        : '$stagePrefix: ${currentActivity.title}';

    return _StageProgress(
      currentLabel: label,
      completedCount: completedCount,
      totalCount: totalCount,
      ratio: ratio.clamp(0.0, 1.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = assignment;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.08),
            blurRadius: 24,
            spreadRadius: 0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: active == null
              ? () => context.go('/assignments')
              : () {
                  final activeStep = active.activities
                      .where((a) => a.status == 'in_progress')
                      .firstOrNull
                      ?.checkpointSequence;
                  final targetUrl = activeStep != null
                      ? '/assignments/${active.id}?step=$activeStep'
                      : '/assignments/${active.id}';
                  context.push(targetUrl);
                },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: active == null
                ? _buildEmptyBody(context)
                : _buildActiveBody(context, active),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyBody(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tugas Aktif',
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tidak Ada Tugas Aktif',
                    style: AppTypography.titleLarge.copyWith(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Semua penugasan Anda saat ini sudah selesai. Cek riwayat untuk melihat laporan sebelumnya.',
          style: AppTypography.bodySmall.copyWith(
            fontSize: 13,
            height: 1.45,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 44,
          child: OutlinedButton(
            onPressed: () => context.go('/history'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.35),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Lihat Riwayat Tugas',
                  style: AppTypography.buttonText.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  AppIcons.arrowForward,
                  size: 16,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveBody(BuildContext context, Assignment active) {
    final stageProgress = _resolveStageProgress(active.activities);
    final activeStep = active.activities
        .where((a) => a.status == 'in_progress')
        .firstOrNull
        ?.checkpointSequence;

    final orig = active.origin?.trim() ?? '';
    final dest = active.destination?.trim() ?? '';
    final routeText = (orig.isNotEmpty && dest.isNotEmpty && orig.toLowerCase() != dest.toLowerCase())
        ? '$orig → $dest'
        : (orig.isNotEmpty
            ? orig
            : (dest.isNotEmpty ? dest : (active.location.trim().isNotEmpty ? active.location.trim() : 'Lokasi belum ditentukan')));

    final cargoText = (active.cargoName?.trim().isNotEmpty ?? false)
        ? active.cargoName!.trim()
        : active.title.trim();
    final qtyText = (active.totalQuantity != null && active.totalQuantity! > 0)
        ? '${active.totalQuantity!.toStringAsFixed(active.totalQuantity!.truncateToDouble() == active.totalQuantity! ? 0 : 1)} ${(active.unit?.trim().isNotEmpty ?? false) ? active.unit!.trim() : 'Unit'}'
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Tugas Aktif',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            GtdStatusBadge(
              status: _resolveBadgeStatus(active.status),
              label: _resolveStatusLabel(active.status),
              fontSize: 11,
              backgroundColor: Colors.white,
              textColor: AppColors.primary,
              showDot: true,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          active.assignmentNumber,
          style: AppTypography.titleLarge.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: AppColors.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedLocation01,
                      size: 15,
                      strokeWidth: 1.9,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      routeText,
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedPackage,
                      size: 15,
                      strokeWidth: 1.9,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      qtyText != null ? '$cargoText · $qtyText' : cargoText,
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (stageProgress != null) ...[
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  stageProgress.currentLabel,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${stageProgress.completedCount}/${stageProgress.totalCount} tahap',
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildCheckpointDots(stageProgress),
        ],
        const SizedBox(height: 16),
        SizedBox(
          height: 46,
          child: ElevatedButton(
            onPressed: () {
              final targetUrl = activeStep != null
                  ? '/assignments/${active.id}?step=$activeStep'
                  : '/assignments/${active.id}';
              context.push(targetUrl);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  activeStep != null
                      ? 'Lanjutkan Tahap $activeStep'
                      : 'Buka Detail Tugas',
                  style: AppTypography.buttonText.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  AppIcons.arrowForward,
                  size: 16,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCheckpointDots(_StageProgress progress) {
    if (progress.totalCount <= 0 || progress.totalCount > 8) {
      return ClipRRect(
        borderRadius: AppRadius.borderPill,
        child: LinearProgressIndicator(
          value: progress.ratio,
          minHeight: 6,
          backgroundColor: AppColors.border,
          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
        ),
      );
    }

    return Row(
      children: [
        for (int i = 0; i < progress.totalCount; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2.5,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: AppRadius.borderPill,
                  color: i <= progress.completedCount
                      ? AppColors.primary
                      : AppColors.border,
                ),
              ),
            ),
          _CheckpointDot(
            isCompleted: i < progress.completedCount,
            isCurrent:
                i == progress.completedCount &&
                progress.completedCount < progress.totalCount,
          ),
        ],
      ],
    );
  }
}

class _CheckpointDot extends StatelessWidget {
  const _CheckpointDot({required this.isCompleted, required this.isCurrent});

  final bool isCompleted;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    if (isCompleted) {
      return Container(
        width: 10,
        height: 10,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
      );
    }
    if (isCurrent) {
      return Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 2.5),
        ),
      );
    }
    return Container(
      width: 9,
      height: 9,
      decoration: const BoxDecoration(
        color: AppColors.borderStrong,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _StageProgress {
  const _StageProgress({
    required this.currentLabel,
    required this.completedCount,
    required this.totalCount,
    required this.ratio,
  });

  final String currentLabel;
  final int completedCount;
  final int totalCount;
  final double ratio;
}
