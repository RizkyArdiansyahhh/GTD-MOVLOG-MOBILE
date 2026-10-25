import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_status_badge.dart';
import '../../domain/entities/assignment.dart';
import '../../domain/entities/assignment_activity.dart';

/// Simplified shipment card matching GTD-MOVLOG minimalist design.
///
/// Displays only:
/// - Shipment number & status badge
/// - Location icon & destination
/// - Subtle divider line
/// - "Progres pengiriman" label & 4 progress dots (single color with border when on-progress)
class AssignmentCard extends StatelessWidget {
  const AssignmentCard({super.key, required this.assignment, this.onTap});

  final Assignment assignment;
  final VoidCallback? onTap;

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

  /// Single theme color used for all 4 progress dots on this card
  Color get _dotBaseColor {
    final st = assignment.status.toLowerCase().replaceAll('-', '_');
    if (st == 'completed' || st == 'selesai' || st == 'delivered') {
      return AppColors.statusSuccess;
    } else if (st == 'pending') {
      return AppColors.statusPending;
    } else {
      return AppColors.statusInTransit;
    }
  }

  BoxDecoration _getCheckpointDotDecoration(int sequence, Color baseColor) {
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
      return BoxDecoration(color: baseColor, shape: BoxShape.circle);
    } else if (status == 'in_progress' || status == 'in_transit') {
      return BoxDecoration(
        color: baseColor.withValues(alpha: 0.25),
        shape: BoxShape.circle,
        border: Border.all(color: baseColor, width: 2.0),
      );
    } else {
      return BoxDecoration(
        color: baseColor.withValues(alpha: 0.2),
        shape: BoxShape.circle,
      );
    }
  }

  Widget _buildProgressDots() {
    final baseColor = _dotBaseColor;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int seq = 1; seq <= 4; seq++) ...[
          if (seq > 1) const SizedBox(width: 8),
          Container(
            key: ValueKey('checkpoint_dot_$seq'),
            width: 12,
            height: 12,
            decoration: _getCheckpointDotDecoration(seq, baseColor),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Top Row: Shipment Identifier & Status Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        assignment.assignmentNumber,
                        style: AppTypography.headlineMedium.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    GtdStatusBadge(status: _badgeStatus, label: _badgeLabel),
                  ],
                ),
                const SizedBox(height: 6),

                // 2. Second Row: Location Pin Icon & Destination
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _destination,
                        style: AppTypography.bodyMedium.copyWith(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                // 3. Subtle Horizontal Divider
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.border,
                  ),
                ),

                // 4. Bottom Row: Progres pengiriman & 4 Progress Dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'Progres pengiriman',
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    _buildProgressDots(),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
