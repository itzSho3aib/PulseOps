import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

enum PulseBadgeVariant { success, warning, danger, info, neutral, cyan }

class PulseBadge extends StatelessWidget {
  final String label;
  final PulseBadgeVariant variant;
  final bool showDot;
  final IconData? icon;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  const PulseBadge({
    super.key,
    required this.label,
    this.variant = PulseBadgeVariant.info,
    this.showDot = true,
    this.icon,
    this.fontSize = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color bg;
    Color text;
    Color border;
    Color dot;

    switch (variant) {
      case PulseBadgeVariant.success:
        bg = const Color(0xFF10B981).withAlpha(isDark ? 35 : 24);
        text = isDark ? const Color(0xFF34D399) : const Color(0xFF047857);
        border = const Color(0xFF10B981).withAlpha(80);
        dot = const Color(0xFF10B981);
        break;
      case PulseBadgeVariant.warning:
        bg = const Color(0xFFF59E0B).withAlpha(isDark ? 35 : 24);
        text = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
        border = const Color(0xFFF59E0B).withAlpha(80);
        dot = const Color(0xFFF59E0B);
        break;
      case PulseBadgeVariant.danger:
        bg = const Color(0xFFEF4444).withAlpha(isDark ? 35 : 24);
        text = isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C);
        border = const Color(0xFFEF4444).withAlpha(80);
        dot = const Color(0xFFEF4444);
        break;
      case PulseBadgeVariant.cyan:
        bg = AppColors.teal.withAlpha(isDark ? 40 : 20);
        text = isDark ? const Color(0xFF7DE7E2) : const Color(0xFF0B716E);
        border = AppColors.teal.withAlpha(70);
        dot = isDark ? const Color(0xFF7DE7E2) : AppColors.teal;
        break;
      case PulseBadgeVariant.neutral:
        bg = isDark ? Colors.white.withAlpha(20) : AppColors.navy.withAlpha(12);
        text = isDark ? Colors.white70 : AppColors.textLightSecondary;
        border = isDark
            ? Colors.white.withAlpha(30)
            : AppColors.navy.withAlpha(30);
        dot = isDark ? Colors.white60 : AppColors.textLightMuted;
        break;
      case PulseBadgeVariant.info:
        bg = (isDark ? AppColors.navyRoyal : AppColors.navy).withAlpha(isDark ? 45 : 20);
        text = isDark ? const Color(0xFF93C5FD) : AppColors.navy;
        border = (isDark ? AppColors.navyBright : AppColors.navy).withAlpha(80);
        dot = isDark ? const Color(0xFF60A5FA) : AppColors.navy;
        break;
    }

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dot,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: dot.withAlpha(180),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
          ],
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: text),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: text,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
