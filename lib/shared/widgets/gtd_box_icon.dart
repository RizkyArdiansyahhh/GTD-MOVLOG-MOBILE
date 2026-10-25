import 'package:flutter/material.dart';

/// Isometric stacked 3D cargo box icon matching GTD design reference.
class GtdBoxIcon extends StatelessWidget {
  const GtdBoxIcon({super.key, this.size = 64.0, this.color = Colors.white});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPainterWidget(color: color),
    );
  }
}

class CustomPainterWidget extends StatelessWidget {
  const CustomPainterWidget({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _IsometricBoxesPainter(color: color));
  }
}

class _IsometricBoxesPainter extends CustomPainter {
  _IsometricBoxesPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // Cube 1: Top Box
    final p1 = Offset(cx, cy - h * 0.28);
    final p2 = Offset(cx + w * 0.22, cy - h * 0.16);
    final p3 = Offset(cx, cy - h * 0.04);
    final p4 = Offset(cx - w * 0.22, cy - h * 0.16);
    final p5 = Offset(cx + w * 0.22, cy + h * 0.08);
    final p6 = Offset(cx, cy + h * 0.20);
    final p7 = Offset(cx - w * 0.22, cy + h * 0.08);

    // Cube 2: Left Bottom Box
    final l1 = Offset(cx - w * 0.22, cy - h * 0.04);
    final l2 = Offset(cx, cy + h * 0.08);
    final l3 = Offset(cx - w * 0.22, cy + h * 0.20);
    final l4 = Offset(cx - w * 0.44, cy + h * 0.08);
    final l5 = Offset(cx - w * 0.22, cy + h * 0.32);
    final l6 = Offset(cx - w * 0.44, cy + h * 0.20);

    // Cube 3: Right Bottom Box
    final r1 = Offset(cx + w * 0.22, cy - h * 0.04);
    final r2 = Offset(cx + w * 0.44, cy + h * 0.08);
    final r3 = Offset(cx + w * 0.22, cy + h * 0.20);
    final r4 = Offset(cx, cy + h * 0.08);
    final r5 = Offset(cx + w * 0.44, cy + h * 0.20);
    final r6 = Offset(cx + w * 0.22, cy + h * 0.32);

    void drawCube(
      Offset top,
      Offset right,
      Offset bottom,
      Offset left,
      Offset mid,
      Offset bLeft,
      Offset bRight,
    ) {
      final pathTop = Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(right.dx, right.dy)
        ..lineTo(mid.dx, mid.dy)
        ..lineTo(left.dx, left.dy)
        ..close();

      final pathLeft = Path()
        ..moveTo(left.dx, left.dy)
        ..lineTo(mid.dx, mid.dy)
        ..lineTo(bottom.dx, bottom.dy)
        ..lineTo(bLeft.dx, bLeft.dy)
        ..close();

      final pathRight = Path()
        ..moveTo(mid.dx, mid.dy)
        ..lineTo(right.dx, right.dy)
        ..lineTo(bRight.dx, bRight.dy)
        ..lineTo(bottom.dx, bottom.dy)
        ..close();

      canvas.drawPath(pathTop, fillPaint);
      canvas.drawPath(pathLeft, fillPaint);
      canvas.drawPath(pathRight, fillPaint);

      canvas.drawPath(pathTop, strokePaint);
      canvas.drawPath(pathLeft, strokePaint);
      canvas.drawPath(pathRight, strokePaint);
    }

    // Draw stacked boxes
    drawCube(p1, p2, p6, p4, p3, p7, p5);
    drawCube(
      l1,
      l2,
      l5,
      l4,
      l3,
      l6,
      Offset(l3.dx + (l2.dx - l3.dx), l3.dy + (l2.dy - l3.dy)),
    );
    drawCube(
      r1,
      r2,
      r6,
      r4,
      r3,
      Offset(r3.dx - (r4.dx - r3.dx), r3.dy + (r4.dy - r3.dy)),
      r5,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
