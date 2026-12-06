import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';

/// Card hierarchy visual variants for GTD UI Kit.
enum GtdCardVariant {
  /// Clean white card with subtle border and very soft ambient shadow
  surface,

  /// Slightly higher elevation for key interactive cards
  elevated,

  /// Soft tonal background without shadow for secondary / grouped info
  tonal,

  /// Crisp border without shadow
  outlined,
}

/// Reusable Gojek-inspired card container component for GTD Logistics App.
///
/// Features consistent 16px corner radius (`AppRadius.borderCard`),
/// balanced internal padding, subtle border, and soft ambient shadow.
class GtdCard extends StatelessWidget {
  const GtdCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.paddingMd,
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.elevation = 0,
    this.color = AppColors.surface,
    this.borderColor = AppColors.border,
    this.borderRadius,
    this.variant = GtdCardVariant.surface,
    this.boxShadow,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final double elevation;
  final Color color;
  final Color borderColor;
  final BorderRadius? borderRadius;
  final GtdCardVariant variant;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = borderRadius ?? AppRadius.borderCard;

    final Color effectiveColor;
    final Color effectiveBorderColor;
    final List<BoxShadow>? effectiveShadows;

    switch (variant) {
      case GtdCardVariant.surface:
        effectiveColor = color;
        effectiveBorderColor = borderColor;
        effectiveShadows = boxShadow ?? AppShadows.card;
      case GtdCardVariant.elevated:
        effectiveColor = color;
        effectiveBorderColor = borderColor;
        effectiveShadows = boxShadow ?? AppShadows.elevated;
      case GtdCardVariant.tonal:
        effectiveColor = color == AppColors.surface
            ? AppColors.surfaceSubtle
            : color;
        effectiveBorderColor = borderColor;
        effectiveShadows = boxShadow;
      case GtdCardVariant.outlined:
        effectiveColor = color;
        effectiveBorderColor = borderColor;
        effectiveShadows = boxShadow;
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: effectiveColor,
        borderRadius: effectiveRadius,
        border: Border.all(color: effectiveBorderColor, width: 1.0),
        boxShadow: effectiveShadows,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: effectiveRadius,
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: effectiveRadius,
                splashColor: AppColors.primary.withValues(alpha: 0.05),
                highlightColor: AppColors.primary.withValues(alpha: 0.03),
                child: Padding(padding: padding, child: child),
              )
            : Padding(padding: padding, child: child),
      ),
    );
  }
}
