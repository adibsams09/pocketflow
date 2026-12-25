import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// PocketFlow logo ("Mengintai", chosen by the developer 25/12/2026): a small
/// dark creature with ears peeking out of a pocket, on a rounded gold tile.
/// Drawn in code (no image file), so it stays sharp at any size.
class PocketFlowLogo extends StatelessWidget {
  final double size;

  /// false = draw only the mark (in gold), without the tile behind it.
  final bool withTile;

  const PocketFlowLogo({super.key, this.size = 64, this.withTile = true});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'PocketFlow logo',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: PocketFlowLogoPainter(
          tile: withTile ? AppColors.gold : null,
          mark: withTile ? AppColors.onPrimary : AppColors.gold,
        ),
      ),
    );
  }
}

/// Draws the logo on a 210 x 210 design grid. Also used by
/// `tool/generate_app_icons.dart` to make the Android launcher icons.
class PocketFlowLogoPainter extends CustomPainter {
  /// Colour of the rounded tile (null = no tile).
  final Color? tile;
  final Color mark;

  /// Size of the design grid compared with the canvas, 1 = fills it.
  final double scale;

  const PocketFlowLogoPainter({this.tile, required this.mark, this.scale = 1});

  /// The head with two eye holes (even-odd rule) above the pocket.
  static Path markPath() => Path()
    ..fillType = PathFillType.evenOdd
    // Head: left ear, right ear, then the flat bottom edge.
    ..moveTo(67.5, 48)
    ..quadraticBezierTo(67.5, 42.5, 72, 45.9)
    ..lineTo(92, 61)
    ..lineTo(118, 61)
    ..lineTo(138, 45.9)
    ..quadraticBezierTo(142.5, 42.5, 142.5, 48)
    ..lineTo(142.5, 94.5)
    ..quadraticBezierTo(142.5, 96.8, 140, 96.8)
    ..lineTo(70, 96.8)
    ..quadraticBezierTo(67.5, 96.8, 67.5, 94.5)
    ..close()
    ..addOval(Rect.fromCircle(center: const Offset(91, 80), radius: 6.4))
    ..addOval(Rect.fromCircle(center: const Offset(119, 80), radius: 6.4))
    // Pocket: almost square at the top, round at the bottom.
    ..addRRect(RRect.fromLTRBAndCorners(
      53.5, 104.8, 156.5, 163, //
      topLeft: const Radius.circular(3),
      topRight: const Radius.circular(3),
      bottomLeft: const Radius.circular(32),
      bottomRight: const Radius.circular(32),
    ));

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 210 * scale;
    canvas.save();
    canvas.translate((size.width - 210 * s) / 2, (size.height - 210 * s) / 2);
    canvas.scale(s);
    final t = tile;
    if (t != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 210, 210), const Radius.circular(50)),
        Paint()..color = t,
      );
    }
    canvas.drawPath(markPath(), Paint()..color = mark);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PocketFlowLogoPainter oldDelegate) =>
      oldDelegate.tile != tile || oldDelegate.mark != mark || oldDelegate.scale != scale;
}
