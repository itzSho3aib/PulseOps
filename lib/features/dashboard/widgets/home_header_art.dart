import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Header illustration drawn in code (no image files): a line heart with a
/// pulse line on a soft rounded shape. Blue only, theme-aware. Scales to the
/// given [height] (96:60 aspect).
class HomeHeaderArt extends StatelessWidget {
  const HomeHeaderArt({super.key, required this.isDark, this.height = 60});
  final bool isDark;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: height * 1.6,
        height: height,
        child: FittedBox(
          child: SizedBox(
            width: 96,
            height: 60,
            child: CustomPaint(painter: _ArtPainter(isDark)),
          ),
        ),
      );
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.dark);
  final bool dark;

  static const _wave = [
    Offset(18, 33), Offset(37, 33), Offset(42, 25), Offset(47, 42),
    Offset(52, 29), Offset(55, 33), Offset(78, 33),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final accent = dark ? const Color(0xFF4DA3FF) : AppColors.primary;
    Paint line() => Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(10, 4, 76, 52), const Radius.circular(26)),
      Paint()
        ..color = accent.withValues(alpha: dark ? 0.16 : 0.12)
        ..isAntiAlias = true,
    );
    final heart = Path()
      ..moveTo(48, 51)
      ..cubicTo(26, 38, 24, 20, 36, 16)
      ..cubicTo(42, 14, 46, 18, 48, 22)
      ..cubicTo(50, 18, 54, 14, 60, 16)
      ..cubicTo(72, 20, 70, 38, 48, 51);
    canvas.drawPath(heart, line());
    final wave = Path()..moveTo(_wave.first.dx, _wave.first.dy);
    for (final o in _wave.skip(1)) {
      wave.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(wave, line());
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.dark != dark;
}
