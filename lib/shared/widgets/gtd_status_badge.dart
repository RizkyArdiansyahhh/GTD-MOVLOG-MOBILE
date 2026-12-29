import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Reusable status badge component for GTD Logistics App.
/// Note: Statuses are provisional UI presentation defaults and do not assume backend API contracts.
class GtdStatusBadge extends StatelessWidget {
  const GtdStatusBadge({
    super.key,
    required this.status,
    this.label,
    this.backgroundColor,
    this.textColor,
    this.borderColor,
    this.dotColor,
    this.fontSize,
    this.padding,
    this.showDot = true,
  });

  /// Status identifier (e.g. 'pending', 'assigned', 'in_transit', 'delivered', 'cancelled', 'failed')
  final String status;

  /// Custom label override (defaults to formatted status string if null)
  final String? label;

  /// Custom background color override
  final Color? backgroundColor;

  /// Custom text color override
  final Color? textColor;

  /// Optional subtle border color
  final Color? borderColor;

  /// Optional indicator dot color override
  final Color? dotColor;

  /// Custom font size (defaults to 12 if null)
  final double? fontSize;

  /// Custom padding override
  final EdgeInsetsGeometry? padding;

  /// Whether to display the leading status indicator dot
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final effectiveLabel = label ?? _formatStatusLabel(status);
    final effectiveBgColor = backgroundColor ?? _getBackgroundColor(status);
    final effectiveFgColor = textColor ?? _getTextColor(status);

    return Container(
      padding:
          padding ??
          const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 3,
            vertical: AppSpacing.xs + 1,
          ),
      decoration: BoxDecoration(
        color: effectiveBgColor,
        borderRadius: AppRadius.borderPill,
        border: borderColor != null ? Border.all(color: borderColor!, width: 1) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor ?? effectiveFgColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.xs + 2),
          ],
          Text(
            effectiveLabel,
            style: AppTypography.labelSmall.copyWith(
              fontSize: fontSize ?? 11.5,
              color: effectiveFgColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  static String _formatStatusLabel(String status) {
    switch (status.toLowerCase().replaceAll('-', '_')) {
      case 'pending':
        return 'Pending';
      case 'assigned':
        return 'Assigned';
      case 'in_transit':
      case 'intransit':
      case 'in_progress':
        return 'In Transit';
      case 'delivered':
      case 'completed':
      case 'selesai':
        return 'Delivered';
      case 'cancelled':
      case 'canceled':
        return 'Cancelled';
      case 'failed':
        return 'Failed';
      default:
        return status;
    }
  }

  static Color _getBackgroundColor(String status) {
    switch (status.toLowerCase().replaceAll('-', '_')) {
      case 'pending':
        return AppColors.statusWarningSoft;
      case 'assigned':
        return AppColors.primarySoft;
      case 'in_transit':
      case 'intransit':
      case 'in_progress':
        return AppColors.statusInTransitSoft;
      case 'delivered':
      case 'completed':
      case 'selesai':
        return AppColors.statusSuccessSoft;
      case 'cancelled':
      case 'canceled':
      case 'failed':
        return AppColors.statusErrorSoft;
      default:
        return AppColors.surfaceMuted;
    }
  }

  static Color _getTextColor(String status) {
    switch (status.toLowerCase().replaceAll('-', '_')) {
      case 'pending':
        return AppColors.statusWarning;
      case 'assigned':
        return AppColors.primary;
      case 'in_transit':
      case 'intransit':
      case 'in_progress':
        return AppColors.statusInTransit;
      case 'delivered':
      case 'completed':
      case 'selesai':
        return AppColors.statusSuccessDark;
      case 'cancelled':
      case 'canceled':
      case 'failed':
        return AppColors.statusErrorDark;
      default:
        return AppColors.textPrimary;
    }
  }
}
