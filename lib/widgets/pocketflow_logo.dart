import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// PocketFlow logo (updated 24/12/2026 from the developer's design): a solid
/// gold "P" carried by a teal wave, on a dark rounded tile.
/// Drawn in code (no image file), so it stays sharp at any size.
class PocketFlowLogo extends StatelessWidget {
  final double size;

  /// false = draw only the mark, without the dark tile behind it.
  final bool withTile;

  const PocketFlowLogo({super.key, this.size = 64, this.withTile = true});

  @override
  Widget build(BuildContext context) {
    final mark = CustomPaint(size: Size.square(size), painter: const _PocketFlowMarkPainter());
    return Semantics(
      label: 'PocketFlow logo',
      image: true,
      child: withTile
          ? Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2E2C58), AppColors.background],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(size * 0.24),
                border: Border.all(color: AppColors.gray300),
              ),
              padding: EdgeInsets.all(size * 0.15),
              child: mark,
            )
          : mark,
    );
  }
}

class _PocketFlowMarkPainter extends CustomPainter {
  const _PocketFlowMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Paths use a 100 x 100 design grid (same as the design file).
    final s = size.shortestSide / 100;
    canvas.save();
    canvas.scale(s);

    // A solid gold "P" ...
    final p = Path()
      ..moveTo(33, 66)
      ..lineTo(33, 25)
      ..lineTo(54, 25)
      ..cubicTo(68, 25, 76, 32, 76, 41.5)
      ..cubicTo(76, 51, 68, 58, 54, 58)
      ..lineTo(33, 58);
    final pPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.gold;
    canvas.drawPath(p, pPaint);

    // ... carried by a teal wave (the "flow"), with a darker lower band.
    final wave = Path()
      ..moveTo(10, 64)
      ..cubicTo(20, 73, 34, 77, 50, 71)
      ..cubicTo(64, 66, 74, 58, 91, 57)
      ..cubicTo(83, 70, 69, 82, 50, 86)
      ..cubicTo(31, 90, 16, 81, 10, 64)
      ..close();
    canvas.drawPath(wave, Paint()..color = AppColors.teal);

    final waveShade = Path()
      ..moveTo(13, 72)
      ..cubicTo(25, 82, 40, 85, 53, 81)
      ..cubicTo(67, 77, 79, 68, 89, 61)
      ..cubicTo(81, 73, 68, 83, 50, 86)
      ..cubicTo(32, 89, 19, 83, 13, 72)
      ..close();
    canvas.drawPath(waveShade, Paint()..color = AppColors.tealDark);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
