import 'package:flutter/material.dart';

/// Vector robot mascot for the AI assistant header (mix of the "Friendly
/// Classic" and "Happy" concepts the user picked): rounded head with side
/// ears, a happy closed-eyes face and a sparkle.
///
/// Drawn with a CustomPainter so it stays crisp at any size and needs no
/// bitmap assets. Colours follow the theme: the antenna stem is light on the
/// dark chip and brand blue on the light chip, so it reads on both.
class AiRobotMascot extends StatelessWidget {
  final double size;
  const AiRobotMascot({super.key, this.size = 42});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      size: Size.square(size),
      painter: _RobotMascotPainter(dark: dark),
    );
  }
}

class _RobotMascotPainter extends CustomPainter {
  final bool dark;
  const _RobotMascotPainter({required this.dark});

  static const _blue = Color(0xFF0A84FF);
  static const _sky = Color(0xFF7DD3FC);
  static const _stemLight = Color(0xFF8BE9FF);

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 48;
    final body = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF66C4FF), _blue],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    Path star(double cx, double cy, double r) {
      final p = Path();
      final i = r * 0.28;
      p.moveTo(cx, cy - r);
      p.quadraticBezierTo(cx + i, cy - i, cx + r, cy);
      p.quadraticBezierTo(cx + i, cy + i, cx, cy + r);
      p.quadraticBezierTo(cx - i, cy + i, cx - r, cy);
      p.quadraticBezierTo(cx - i, cy - i, cx, cy - r);
      p.close();
      return p;
    }

    RRect rr(double l, double t, double w, double h, double r) =>
        RRect.fromRectAndRadius(
            Rect.fromLTWH(l * u, t * u, w * u, h * u), Radius.circular(r * u));

    // Antenna: stem and dot in a tone that reads on both chips.
    final stemColor = dark ? _stemLight : _blue;
    final stem = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.9 * u
      ..color = stemColor;
    canvas.drawLine(Offset(24 * u, 11 * u), Offset(24 * u, 6.5 * u), stem);
    canvas.drawCircle(Offset(24 * u, 4.5 * u), 2.1 * u, Paint()..color = stemColor);

    // Head + ears
    canvas.drawRRect(rr(10, 11, 28, 23, 8.5), body);
    canvas.drawRRect(rr(7.6, 19, 3.4, 8, 1.6), body);
    canvas.drawRRect(rr(37, 19, 3.4, 8, 1.6), body);

    // Happy closed eyes
    final eye = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2 * u
      ..color = Colors.white;
    canvas.drawArc(
        Rect.fromLTWH(17.2 * u, 19.4 * u, 5.2 * u, 4.6 * u), 3.34, 2.6, false, eye);
    canvas.drawArc(
        Rect.fromLTWH(25.6 * u, 19.4 * u, 5.2 * u, 4.6 * u), 3.34, 2.6, false, eye);

    // Smile
    final smile = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.0 * u
      ..color = Colors.white;
    canvas.drawArc(
        Rect.fromLTWH(20.6 * u, 25.2 * u, 6.8 * u, 5 * u), 0.42, 2.3, false, smile);

    // Blush
    canvas.drawCircle(Offset(16.2 * u, 25.6 * u), 1.4 * u, Paint()..color = Colors.white38);
    canvas.drawCircle(Offset(31.8 * u, 25.6 * u), 1.4 * u, Paint()..color = Colors.white38);

    // Sparkle
    canvas.drawPath(star(39.5 * u, 9 * u, 4.6 * u), Paint()..color = _sky);
  }

  @override
  bool shouldRepaint(_RobotMascotPainter old) => old.dark != dark;
}
