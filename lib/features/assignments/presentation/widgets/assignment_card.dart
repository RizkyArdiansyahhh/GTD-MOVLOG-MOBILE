import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_status_badge.dart';
import '../../domain/entities/assignment.dart';
import '../../domain/entities/assignment_activity.dart';

/// Purposeful Shipping Session Card matching GTD-MOVLOG minimalist design.
///
/// Displays:
/// - Shipment number & status badge
/// - Location icon (`AppIcons.location`) & destination
/// - Subtle divider line
/// - "Progres pengiriman" label & 4 checkpoint progress dots
class AssignmentCard extends StatelessWidget {
  const AssignmentCard({
    super.key,
    required this.assignment,
    this.onTap,
    this.onExportPdf,
    this.isExporting = false,
  });

  final Assignment assignment;
  final VoidCallback? onTap;
  final VoidCallback? onExportPdf;
  final bool isExporting;

  String get _destination {
    final customer = assignment.customerName?.trim();
    if (customer != null && customer.isNotEmpty) {
      return customer;
    }
    final loc = assignment.location.trim();
    if (loc.isNotEmpty) {
      return loc;
    }
    return 'Tujuan belum ditentukan';
  }

  /// Maps status to normalized status token for badge styling
  String get _badgeStatus {
    final st = assignment.status.toLowerCase().replaceAll('-', '_');
    if (st == 'completed' || st == 'selesai' || st == 'delivered') {
      return 'delivered';
    } else if (st == 'pending') {
      return 'pending';
    } else {
      return 'in_transit';
    }
  }

  Color get _badgeDotColor {
    switch (_badgeStatus) {
      case 'delivered':
        return AppColors.statusSuccess;
      case 'pending':
        return AppColors.statusWarning;
      default:
        return AppColors.primary;
    }
  }

  /// Indonesian status label matching UI design
  String get _badgeLabel {
    final st = assignment.status.toLowerCase().replaceAll('-', '_');
    if (st == 'completed' || st == 'selesai' || st == 'delivered') {
      return 'Terkirim';
    } else if (st == 'pending') {
      return 'Tertunda';
    } else {
      return 'Dalam perjalanan';
    }
  }

  BoxDecoration _getCheckpointDotDecoration(int sequence) {
    AssignmentActivity? activity;
    for (final a in assignment.activities) {
      if (a.checkpointSequence == sequence) {
        activity = a;
        break;
      }
    }

    if (activity == null && sequence - 1 < assignment.activities.length) {
      activity = assignment.activities[sequence - 1];
    }

    final isDelivered =
        assignment.status.toLowerCase() == 'delivered' ||
        assignment.status.toLowerCase() == 'completed' ||
        assignment.status.toLowerCase() == 'selesai';

    final status = activity?.status.toLowerCase() ?? '';

    if (isDelivered || status == 'completed') {
      return const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      );
    } else if (status == 'in_progress' ||
        status == 'active' ||
        status == 'in_transit') {
      return BoxDecoration(
        color: AppColors.secondary,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary, width: 1.8),
      );
    } else {
      return const BoxDecoration(
        color: Color(0xFFE2E8F0),
        shape: BoxShape.circle,
      );
    }
  }

  bool _isDotCompleted(int sequence) {
    final isDelivered =
        assignment.status.toLowerCase() == 'delivered' ||
        assignment.status.toLowerCase() == 'completed' ||
        assignment.status.toLowerCase() == 'selesai';
    if (isDelivered) return true;

    AssignmentActivity? activity;
    for (final a in assignment.activities) {
      if (a.checkpointSequence == sequence) {
        activity = a;
        break;
      }
    }
    if (activity == null && sequence - 1 < assignment.activities.length) {
      activity = assignment.activities[sequence - 1];
    }
    return (activity?.status.toLowerCase() ?? '') == 'completed';
  }

  Widget _buildProgressDots() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int seq = 1; seq <= 4; seq++) ...[
          if (seq > 1)
            Container(
              width: 10,
              height: 2,
              color: _isDotCompleted(seq - 1)
                  ? AppColors.primary
                  : const Color(0xFFE2E8F0),
            ),
          Container(
            key: ValueKey('checkpoint_dot_$seq'),
            width: 10,
            height: 10,
            decoration: _getCheckpointDotDecoration(seq),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Top Row: Shipment Identifier & Soft Status Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Shipment ID:',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            assignment.assignmentNumber,
                            style: AppTypography.titleMedium.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GtdStatusBadge(
                      status: _badgeStatus,
                      label: _badgeLabel,
                      backgroundColor: AppColors.surfaceMuted,
                      borderColor: AppColors.border,
                      textColor: AppColors.textPrimary,
                      dotColor: _badgeDotColor,
                      fontSize: 11,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // 2. Second Row: Location Pin Icon & Destination
                Row(
                  children: [
                    const Icon(
                      AppIcons.locationOutline,
                      size: 15,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _destination,
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                // 3. Subtle Horizontal Divider
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.borderSubtle,
                  ),
                ),

                // 4. Bottom Row: Progres pengiriman & 4 Connected Progress Dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Progres pengiriman',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    _buildProgressDots(),
                  ],
                ),
                if (onExportPdf != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: isExporting ? null : onExportPdf,
                      icon: isExporting
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            )
                          : const Icon(
                              Icons.picture_as_pdf_outlined,
                              size: 16,
                              color: AppColors.primary,
                            ),
                      label: Text(
                        isExporting ? 'Mengunduh PDF...' : 'Export Laporan PDF',
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        side: BorderSide(
                          color: AppColors.primary.withValues(alpha: 0.35),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.04,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
