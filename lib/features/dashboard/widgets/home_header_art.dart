import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Which header illustration is shown (1 line heart, 2 pulse orb, 3 flat scene).
int homeArtVariant = 1;

/// Small vector header art, drawn in code (no image files). Blue only,
/// theme-aware, shown at 96 x 60.
class HomeHeaderArt extends StatelessWidget {
  const HomeHeaderArt({super.key, required this.isDark, this.variant});
  final bool isDark;
  final int? variant;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 96,
        height: 60,
        child: FittedBox(
          child: SizedBox(
            width: 96,
            height: 60,
            child: CustomPaint(painter: _ArtPainter(variant ?? homeArtVariant, isDark)),
          ),
        ),
      );
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.v, this.dark);
  final int v;
  final bool dark;

  static const _wave = [
    Offset(18, 33), Offset(37, 33), Offset(42, 25), Offset(47, 42),
    Offset(52, 29), Offset(55, 33), Offset(78, 33),
  ];

  Path _wavePath() {
    final p = Path()..moveTo(_wave.first.dx, _wave.first.dy);
    for (final o in _wave.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final accent = dark ? const Color(0xFF4DA3FF) : AppColors.primary;
    final tint = accent.withValues(alpha: dark ? 0.16 : 0.12);
    Paint fill(Color c) => Paint()..color = c..isAntiAlias = true;
    Paint line(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (v == 1) {
      // Line heart with a pulse line, on a soft rounded shape.
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(10, 4, 76, 52), const Radius.circular(26)),
        fill(tint),
      );
      final heart = Path()
        ..moveTo(48, 51)
        ..cubicTo(26, 38, 24, 20, 36, 16)
        ..cubicTo(42, 14, 46, 18, 48, 22)
        ..cubicTo(50, 18, 54, 14, 60, 16)
        ..cubicTo(72, 20, 70, 38, 48, 51);
      canvas.drawPath(heart, line(accent, 2.4));
      canvas.drawPath(_wavePath(), line(accent, 2.4));
    } else if (v == 2) {
      // Soft gradient orb carrying the pulse wave.
      final c = const Offset(52, 30);
      canvas.drawCircle(const Offset(24, 40), 11, fill(accent.withValues(alpha: dark ? 0.22 : 0.16)));
      canvas.drawCircle(const Offset(80, 12), 5, fill(accent.withValues(alpha: dark ? 0.3 : 0.22)));
      canvas.drawCircle(
        c,
        25,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.5),
            colors: dark
                ? const [Color(0xFF6DB8FF), Color(0xFF0A5FCC)]
                : const [Color(0xFF8CCBFF), Color(0xFF0A84FF)],
          ).createShader(Rect.fromCircle(center: c, radius: 25)),
      );
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: 25)));
      canvas.translate(c.dx - 48, c.dy - 33);
      canvas.drawPath(_wavePath().shift(const Offset(2, 0)), line(Colors.white, 2.4));
      canvas.restore();
    } else {
      // Flat duotone scene: clinic building and a tree, lots of air.
      final deep = dark ? const Color(0xFF2E7CE0) : const Color(0xFF0A6FE8);
      final light = dark ? const Color(0xFF16345C) : const Color(0xFFCFE6FF);
      canvas.drawCircle(const Offset(48, 32), 27, fill(tint));
      // wing
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(24, 32, 16, 18), const Radius.circular(3)), fill(light));
      // main block
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(38, 20, 26, 30), const Radius.circular(4)), fill(deep));
      // cross
      final w = fill(Colors.white);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(49, 24, 4, 12), const Radius.circular(1)), w);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(45, 28, 12, 4), const Radius.circular(1)), w);
      // door
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(47, 41, 8, 9), const Radius.circular(2)), fill(light));
      // tree
      canvas.drawRect(const Rect.fromLTWH(71.2, 41, 1.8, 9), fill(deep));
      canvas.drawCircle(const Offset(72, 38), 6, fill(light));
      // ground
      canvas.drawLine(const Offset(18, 50.5), const Offset(80, 50.5), line(deep, 1.6));
    }
  }

  @override
  bool shouldRepaint(_ArtPainter o) => o.v != v || o.dark != dark;
}
