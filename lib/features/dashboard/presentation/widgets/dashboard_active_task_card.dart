import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Custom painter rendering 3D isometric logistics cardboard packages
/// with realistic lighting, top tape, and parcel shipping labels.
class CargoBoxesPainter extends CustomPainter {
  const CargoBoxesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Back/Larger Cargo Box
    _drawIsometricBox(
      canvas,
      center: Offset(size.width * 0.42, size.height * 0.44),
      width: 58,
      height: 52,
      topColor: AppColors.secondary,
      leftColor: AppColors.secondaryVariant,
      rightColor: AppColors.secondaryVariant.withValues(alpha: 0.85),
      hasLabel: true,
    );

    // 2. Front/Smaller Cargo Box
    _drawIsometricBox(
      canvas,
      center: Offset(size.width * 0.78, size.height * 0.62),
      width: 44,
      height: 38,
      topColor: AppColors.secondary,
      leftColor: AppColors.secondaryVariant,
      rightColor: AppColors.secondaryVariant.withValues(alpha: 0.85),
      hasLabel: false,
    );
  }

  void _drawIsometricBox(
    Canvas canvas, {
    required Offset center,
    required double width,
    required double height,
    required Color topColor,
    required Color leftColor,
    required Color rightColor,
    required bool hasLabel,
  }) {
    final hw = width / 2;
    final hh = height / 2;
    final dy = hh * 0.46;
    final boxH = hh * 0.90;

    // Drop shadow under box
    final shadowPath = Path()
      ..moveTo(center.dx, center.dy + boxH + 6)
      ..lineTo(center.dx + hw + 4, center.dy - dy + boxH + 6)
      ..lineTo(center.dx, center.dy - dy * 2 + boxH + 12)
      ..lineTo(center.dx - hw - 4, center.dy - dy + boxH + 6)
      ..close();
    canvas.drawPath(
      shadowPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Top face
    final topPath = Path()
      ..moveTo(center.dx, center.dy - dy * 2)
      ..lineTo(center.dx + hw, center.dy - dy)
      ..lineTo(center.dx, center.dy)
      ..lineTo(center.dx - hw, center.dy - dy)
      ..close();
    canvas.drawPath(topPath, Paint()..color = topColor);

    // Top tape strip
    final tapePath = Path()
      ..moveTo(center.dx, center.dy - dy * 2)
      ..lineTo(center.dx + hw * 0.22, center.dy - dy * 1.78)
      ..lineTo(center.dx, center.dy - dy * 0.22)
      ..lineTo(center.dx - hw * 0.22, center.dy - dy * 0.44)
      ..close();
    canvas.drawPath(
      tapePath,
      Paint()..color = AppColors.surface.withValues(alpha: 0.5),
    );

    // Left face
    final leftPath = Path()
      ..moveTo(center.dx - hw, center.dy - dy)
      ..lineTo(center.dx, center.dy)
      ..lineTo(center.dx, center.dy + boxH)
      ..lineTo(center.dx - hw, center.dy - dy + boxH)
      ..close();
    canvas.drawPath(leftPath, Paint()..color = leftColor);

    // Right face
    final rightPath = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(center.dx + hw, center.dy - dy)
      ..lineTo(center.dx + hw, center.dy - dy + boxH)
      ..lineTo(center.dx, center.dy + boxH)
      ..close();
    canvas.drawPath(rightPath, Paint()..color = rightColor);

    // Small shipping label barcode print on right face
    if (hasLabel) {
      final labelPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
      final labelPath = Path()
        ..moveTo(center.dx + 4, center.dy + 4)
        ..lineTo(center.dx + 16, center.dy - 1)
        ..lineTo(center.dx + 16, center.dy + 12)
        ..lineTo(center.dx + 4, center.dy + 17)
        ..close();
      canvas.drawPath(labelPath, labelPaint);

      // Barcode mini lines
      final linePaint = Paint()
        ..color = AppColors.primary
        ..strokeWidth = 1.0;
      canvas.drawLine(
        Offset(center.dx + 7, center.dy + 6),
        Offset(center.dx + 7, center.dy + 13),
        linePaint,
      );
      canvas.drawLine(
        Offset(center.dx + 10, center.dy + 4),
        Offset(center.dx + 10, center.dy + 11),
        linePaint,
      );
      canvas.drawLine(
        Offset(center.dx + 13, center.dy + 2),
        Offset(center.dx + 13, center.dy + 9),
        linePaint,
      );
    }

    // Subtle edge highlight lines
    final strokePaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawPath(topPath, strokePaint);
    canvas.drawPath(leftPath, strokePaint);
    canvas.drawPath(rightPath, strokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Hero Active Task Card matching reference visual design (GTD Navy brand gradient,
/// prominent ID/title, gold pill action button, and isometric cargo boxes).
class DashboardActiveTaskCard extends StatelessWidget {
  const DashboardActiveTaskCard({
    super.key,
    this.waybillNumber,
    this.route,
    this.assignmentId,
    this.status = 'in_transit',
  });

  final String? waybillNumber;
  final String? route;
  final String? assignmentId;
  final String status;

  @override
  Widget build(BuildContext context) {
    final hasTask = assignmentId != null && assignmentId!.isNotEmpty;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 156),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.primaryVariant,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // Background subtle glow circles
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
            ),

            // 3D Cardboard Packages Graphic on the Right
            const Positioned(
              right: 12,
              bottom: 12,
              top: 12,
              width: 140,
              child: CustomPaint(
                painter: CargoBoxesPainter(),
                size: Size(140, 130),
              ),
            ),

            // Left Side Operational Details
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Tag / Label
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'TUGAS AKTIF HARI INI',
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Main Title / Waybill
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 190),
                    child: Text(
                      hasTask
                          ? (waybillNumber ?? 'Penugasan Aktif')
                          : 'Siap Beroperasi',
                      style: AppTypography.headlineMedium.copyWith(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  const SizedBox(height: 4),

                  // Subtitle / Route
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 190),
                    child: Text(
                      hasTask
                          ? (route ?? 'Rute Pengiriman Sedang Berjalan')
                          : 'Semua penugasan operasional telah selesai atau belum dimulai.',
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.92),
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Action Button (matching the dark pill "GET DISCOUNT" style)
                  InkWell(
                    onTap: () {
                      if (hasTask) {
                        context.push('/assignments/$assignmentId');
                      } else {
                        context.go('/assignments');
                      }
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            hasTask ? 'BUKA DETAIL' : 'LIHAT PENUGASAN',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
