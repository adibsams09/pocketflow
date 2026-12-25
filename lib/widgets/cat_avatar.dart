import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

/// Profile avatars (added 24/12/2026): six cat breeds drawn in code, so no
/// image files or uploads are needed. The chosen breed's [key] is saved in
/// `profiles.avatar_key` (migration 0010).
enum CatBreed {
  calico('calico'),
  siamese('siamese'),
  tabby('tabby'),
  oyen('oyen'),
  britishShorthair('british_shorthair'),
  maineCoon('maine_coon');

  const CatBreed(this.key);

  /// Value stored in the database.
  final String key;

  /// The breed for a stored key, or null (no avatar: show initials).
  static CatBreed? fromKey(String? key) {
    for (final b in values) {
      if (b.key == key) return b;
    }
    return null;
  }

  String get label => switch (this) {
        CatBreed.calico => S.current.catCalico,
        CatBreed.siamese => S.current.catSiamese,
        CatBreed.tabby => S.current.catTabby,
        CatBreed.oyen => S.current.catOyen,
        CatBreed.britishShorthair => S.current.catBritishShorthair,
        CatBreed.maineCoon => S.current.catMaineCoon,
      };
}

/// A round cat avatar of [breed] at [size] logical pixels.
class CatAvatar extends StatelessWidget {
  const CatAvatar({super.key, required this.breed, this.size = 52});

  final CatBreed breed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: breed.label,
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _CatPainter(_looks[breed]!)),
      ),
    );
  }
}

// ---- Drawing (a 100 x 100 grid, scaled to the widget size) ----

class _Look {
  const _Look({
    required this.background,
    required this.fur,
    required this.innerEar,
    required this.eyes,
    this.leftEar,
    this.rightEar,
    this.muzzle,
    this.nose = const Color(0xFFE58A9A),
    this.stripes,
    this.shape = _Shape.standard,
    this.patches = const [],
    this.mask,
    this.straightStripes = false,
  });

  final Color background;
  final Color fur;
  final Color innerEar;
  final Color eyes;
  final Color? leftEar; // ear colour when it differs from the fur
  final Color? rightEar;
  final Color? muzzle;
  final Color nose;
  final Color? stripes;
  final _Shape shape;
  final List<(Color, List<double>)> patches; // closed cubic outlines
  final Color? mask; // Siamese face shading
  final bool straightStripes; // Oyen forehead
}

enum _Shape { standard, round, fluffy }

const _looks = <CatBreed, _Look>{
  CatBreed.calico: _Look(
    background: Color(0xFFF4B740),
    fur: Color(0xFFF7F2EA),
    innerEar: Color(0xFFF2B7C0),
    eyes: Color(0xFF7BB661),
    leftEar: Color(0xFFE58B3A),
    rightEar: Color(0xFF2E2A33),
    patches: [
      (Color(0xFFE58B3A), <double>[17, 30, 30, 26, 44, 34, 46, 44, 40, 50, 26, 52, 16, 50]),
      (Color(0xFF2E2A33), <double>[84, 30, 70, 26, 58, 36, 58, 46, 66, 50, 78, 52, 86, 48]),
      (Color(0xFFE58B3A), <double>[60, 80, 66, 74, 76, 74, 84, 78, 84, 84, 84, 90, 60, 90]),
    ],
  ),
  CatBreed.siamese: _Look(
    background: Color(0xFF1CC6D6),
    fur: Color(0xFFF1E6D3),
    innerEar: Color(0xFFC9A48E),
    eyes: Color(0xFF4FA8E8),
    leftEar: Color(0xFF5B4033),
    rightEar: Color(0xFF5B4033),
    muzzle: Color(0xFF5B4033),
    nose: Color(0xFF3A2A22),
    mask: Color(0x8C8A6A55),
  ),
  CatBreed.tabby: _Look(
    background: Color(0xFF8B6CF6),
    fur: Color(0xFFA39280),
    innerEar: Color(0xFFE3B3A8),
    eyes: Color(0xFF8CC152),
    stripes: Color(0xFF5E5246),
  ),
  CatBreed.oyen: _Look(
    background: Color(0xFF2E2C58),
    fur: Color(0xFFF2A04B),
    innerEar: Color(0xFFF7C6B8),
    eyes: Color(0xFF9AC93F),
    muzzle: Color(0xFFFAD9AE),
    stripes: Color(0xFFCF7322),
    straightStripes: true,
  ),
  CatBreed.britishShorthair: _Look(
    background: Color(0xFFF2703F),
    fur: Color(0xFF8E9AAF),
    innerEar: Color(0xFFC7A9B4),
    eyes: Color(0xFFE8963A),
    muzzle: Color(0xFFA3AEC0),
    shape: _Shape.round,
  ),
  CatBreed.maineCoon: _Look(
    background: Color(0xFF0E9AA8),
    fur: Color(0xFF8A6243),
    innerEar: Color(0xFFE4B3A0),
    eyes: Color(0xFFC9C93A),
    stripes: Color(0xFF5A3F2B),
    shape: _Shape.fluffy,
  ),
};

class _CatPainter extends CustomPainter {
  _CatPainter(this.look);

  final _Look look;

  static Path _poly(List<double> p) {
    final path = Path()..moveTo(p[0], p[1]);
    for (var i = 2; i < p.length; i += 2) {
      path.lineTo(p[i], p[i + 1]);
    }
    return path..close();
  }

  /// Closed outline: a start point, then cubic segments (6 numbers each).
  static Path _blob(List<double> p) {
    final path = Path()..moveTo(p[0], p[1]);
    for (var i = 2; i + 5 < p.length; i += 6) {
      path.cubicTo(p[i], p[i + 1], p[i + 2], p[i + 3], p[i + 4], p[i + 5]);
    }
    return path..close();
  }

  static Paint _fill(Color c) => Paint()..color = c;

  static Paint _line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    // Round background; the Maine Coon's ear tufts may peek over its edge.
    canvas.drawCircle(const Offset(50, 50), 50, _fill(look.background));

    // Ears: outer, then inner.
    final (List<double> outerL, List<double> outerR, List<double> innerL, List<double> innerR) = switch (look.shape) {
      _Shape.standard => (
          <double>[21, 46, 24, 14, 45, 32],
          <double>[79, 46, 76, 14, 55, 32],
          <double>[26, 38, 27.5, 22, 39, 32],
          <double>[74, 38, 72.5, 22, 61, 32],
        ),
      _Shape.round => (
          <double>[20, 48, 25, 22, 42, 34],
          <double>[80, 48, 75, 22, 58, 34],
          <double>[25, 42, 27.5, 29, 36, 35],
          <double>[75, 42, 72.5, 29, 64, 35],
        ),
      _Shape.fluffy => (
          <double>[22, 46, 22, 6, 46, 30],
          <double>[78, 46, 78, 6, 54, 30],
          <double>[26, 38, 26, 17, 39, 31],
          <double>[74, 38, 74, 17, 61, 31],
        ),
    };
    canvas.drawPath(_poly(outerL), _fill(look.leftEar ?? look.fur));
    canvas.drawPath(_poly(outerR), _fill(look.rightEar ?? look.fur));
    canvas.drawPath(_poly(innerL), _fill(look.innerEar));
    canvas.drawPath(_poly(innerR), _fill(look.innerEar));

    if (look.shape == _Shape.fluffy) {
      // Maine Coon: lynx tufts on the ears and a ruff under the face.
      final tuft = _line(look.stripes!, 2);
      canvas.drawLine(const Offset(22, 6), const Offset(19, 0), tuft);
      canvas.drawLine(const Offset(22, 6), const Offset(25, 0), tuft);
      canvas.drawLine(const Offset(78, 6), const Offset(75, 0), tuft);
      canvas.drawLine(const Offset(78, 6), const Offset(81, 0), tuft);
      canvas.drawPath(
        _poly(<double>[15, 64, 10, 74, 20, 74, 16, 84, 27, 81, 28, 92, 38, 86, 44, 95, 50, 87, 56, 95, 62, 86, 72, 92, 73, 81, 84, 84, 80, 74, 90, 74, 85, 64]),
        _fill(const Color(0xFFD9B48F)),
      );
    }

    // Head, with markings clipped inside it.
    final head = look.shape == _Shape.round
        ? Rect.fromCenter(center: const Offset(50, 59), width: 72, height: 60)
        : Rect.fromCenter(center: const Offset(50, 58), width: 66, height: 58);
    canvas.drawOval(head, _fill(look.fur));
    canvas.save();
    canvas.clipPath(Path()..addOval(head));
    for (final (color, outline) in look.patches) {
      canvas.drawPath(_blob(outline), _fill(color));
    }
    if (look.mask != null) {
      canvas.drawOval(Rect.fromCenter(center: const Offset(50, 64), width: 38, height: 34), _fill(look.mask!));
    }
    final stripes = look.stripes;
    if (stripes != null) {
      if (look.straightStripes) {
        // Oyen: three straight forehead stripes.
        final s = _line(stripes, 3);
        canvas.drawLine(const Offset(43, 31), const Offset(45, 41), s);
        canvas.drawLine(const Offset(50, 30), const Offset(50, 40), s);
        canvas.drawLine(const Offset(57, 31), const Offset(55, 41), s);
      } else {
        // Tabby and Maine Coon: the classic "M" on the forehead.
        final m = Path()
          ..moveTo(41.5, 32)
          ..lineTo(44.5, 41.5)
          ..lineTo(50, 36)
          ..lineTo(55.5, 41.5)
          ..lineTo(58.5, 32);
        canvas.drawPath(m, _line(stripes, look.shape == _Shape.fluffy ? 2.6 : 3));
      }
      if (look.shape == _Shape.standard) {
        final s = _line(stripes, 3);
        canvas.drawLine(const Offset(17, 56), const Offset(28, 58), s);
        canvas.drawLine(const Offset(18, 64), const Offset(29, 63), s);
        canvas.drawLine(const Offset(83, 56), const Offset(72, 58), s);
        canvas.drawLine(const Offset(82, 64), const Offset(71, 63), s);
      }
    }
    if (look.shape == _Shape.fluffy) {
      canvas.drawOval(Rect.fromCenter(center: const Offset(50, 83), width: 44, height: 20), _fill(const Color(0xFFD9B48F)));
    }
    canvas.restore();

    if (look.muzzle != null) {
      canvas.drawOval(Rect.fromCenter(center: const Offset(50, 69), width: 26, height: 18), _fill(look.muzzle!));
    }

    // Eyes.
    final eyeR = look.shape == _Shape.round ? const Size(13, 13) : const Size(10, 13);
    for (final x in [38.0, 62.0]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, 56), width: eyeR.width, height: eyeR.height), _fill(look.eyes));
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 56.5), width: eyeR.width * 0.42, height: eyeR.height * 0.8),
        _fill(const Color(0xFF1B1A2E)),
      );
      canvas.drawCircle(Offset(x + 1.6, 53.6), 1.3, _fill(Colors.white));
    }

    // Nose and mouth.
    canvas.drawPath(_poly(<double>[46.5, 64, 53.5, 64, 50, 68]), _fill(look.nose));
    final mouth = Path()
      ..moveTo(50, 68)
      ..quadraticBezierTo(47, 72, 43.5, 70.5)
      ..moveTo(50, 68)
      ..quadraticBezierTo(53, 72, 56.5, 70.5);
    canvas.drawPath(mouth, _line(const Color(0xFF3A2E2E), 1.6));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CatPainter oldDelegate) => oldDelegate.look != look;
}
