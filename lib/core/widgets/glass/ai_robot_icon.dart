import 'package:flutter/material.dart';

/// Robot head with "AI" cut out of it. Drawn, not a font glyph, so it stays
/// legible at tab size and is clearly different from the chat bubble.
class AiRobotIcon extends StatelessWidget {
  final Color color;
  final Paint? foreground;
  final double size;
  const AiRobotIcon({super.key, required this.color, this.foreground, this.size = 24});

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size.square(size), painter: _RobotPainter(color, foreground));
}

class _RobotPainter extends CustomPainter {
  final Color color;
  final Paint? foreground;
  const _RobotPainter(this.color, this.foreground);

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    final fill = foreground ?? (Paint()..color = color);
    // Everything is plain filled paths (no layer), so the tab bar's blend-mode
    // tint paints work on it. "AI" is a hole cut out of the head.
    Path rr(double l, double t, double w, double h, double r) => Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(l * u, t * u, w * u, h * u), Radius.circular(r * u)));
    Path poly(List<double> p) {
      final path = Path()..moveTo(p[0] * u, p[1] * u);
      for (var i = 2; i < p.length; i += 2) {
        path.lineTo(p[i] * u, p[i + 1] * u);
      }
      return path..close();
    }

    final head = rr(3.4, 5.4, 17.2, 15.4, 5);
    const dx = 0.8;
    Path a(List<double> p) => poly([
          for (var i = 0; i < p.length; i += 2) ...[p[i] + dx, p[i + 1]]
        ]);
    final letters = [
      a([6.4, 17.4, 8.3, 17.4, 10.5, 9.6, 8.7, 9.6]),
      a([12.8, 17.4, 10.9, 17.4, 8.7, 9.6, 10.5, 9.6]),
      a([7.9, 14.0, 11.3, 14.0, 11.3, 15.5, 7.9, 15.5]),
      a([14.2, 9.6, 16.0, 9.6, 16.0, 17.4, 14.2, 17.4]),
    ];
    var face = head;
    for (final l in letters) {
      face = Path.combine(PathOperation.difference, face, l);
    }
    // Antenna, ears.
    canvas.drawPath(rr(11, 2.2, 2, 3.4, 1), fill);
    canvas.drawCircle(Offset(12 * u, 2.6 * u), 1.9 * u, fill);
    canvas.drawPath(rr(0.6, 11, 2.6, 6, 1.3), fill);
    canvas.drawPath(rr(20.8, 11, 2.6, 6, 1.3), fill);
    canvas.drawPath(face, fill);
  }

  @override
  bool shouldRepaint(_RobotPainter old) => old.color != color || old.foreground != foreground;
}
