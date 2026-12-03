import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The Official PulseOps Brand Wave Mark from the project designs:
/// Cyan-to-Blue smooth organic ECG heartbeat wave with trailing node dot.
class PulseOpsMark extends StatelessWidget {
  final double size;
  final bool withGlow;

  const PulseOpsMark({
    super.key,
    this.size = 36,
    this.withGlow = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget mark = SvgPicture.asset(
      'assets/icons/pulseops_wave_vector.svg',
      width: size * 2.2,
      height: size,
      fit: BoxFit.contain,
    );

    if (withGlow) {
      mark = Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00B4D8).withValues(alpha: 0.35),
              blurRadius: size * 0.4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: mark,
      );
    }

    return SizedBox(
      width: size * 2.2,
      height: size,
      child: mark,
    );
  }
}

/// The Full Official PulseOps Logo with the organic wave mark and typography.
/// Matches the reference UI in `1 - Patient Login Screen.png` and `2 - Patient Home Dashboard.png`.
class PulseOpsLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool? isDark;
  final String? subtitle;
  final bool isStacked;
  final Color? textColor;

  const PulseOpsLogo({
    super.key,
    this.size = 36,
    this.showText = true,
    this.isDark,
    this.subtitle,
    this.isStacked = false,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveDark =
        isDark ?? (Theme.of(context).brightness == Brightness.dark);
    final titleColor =
        textColor ?? (effectiveDark ? Colors.white : const Color(0xFF0F172A));
    final opsColor =
        effectiveDark ? const Color(0xFF2DD4CF) : const Color(0xFF0A84FF);

    if (isStacked) {
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            PulseOpsMark(size: size * 1.3),
            if (showText) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    'Pulse',
                    style: TextStyle(
                      fontSize: size * 0.95,
                      fontWeight: FontWeight.w900,
                      color: titleColor,
                      letterSpacing: -0.6,
                      height: 1.0,
                    ),
                  ),
                  Text(
                    'Ops',
                    style: TextStyle(
                      fontSize: size * 0.95,
                      fontWeight: FontWeight.w900,
                      color: opsColor,
                      letterSpacing: -0.6,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: size * 0.32,
                    fontWeight: FontWeight.w700,
                    color: opsColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ],
          ],
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          PulseOpsMark(size: size),
          if (showText) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Pulse',
                          style: TextStyle(
                            fontSize: size * 0.72,
                            fontWeight: FontWeight.w900,
                            color: titleColor,
                            letterSpacing: -0.5,
                            height: 1.1,
                          ),
                        ),
                        TextSpan(
                          text: 'Ops',
                          style: TextStyle(
                            fontSize: size * 0.72,
                            fontWeight: FontWeight.w900,
                            color: opsColor,
                            letterSpacing: -0.5,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: size * 0.28,
                        fontWeight: FontWeight.w700,
                        color: opsColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
