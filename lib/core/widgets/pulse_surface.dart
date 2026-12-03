import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// The one card used across the app. Colours come from the resolved theme,
/// so it is a white card in light and a dark card in dark, never a fixed one.
class PulseSurface extends StatelessWidget {
  const PulseSurface({
    super.key,
    required this.child,
    this.radius = 14,
    this.padding,
    this.highlight = false,
    this.onTap,
    this.height,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;

  /// Accent-tinted card (for the primary action).
  final bool highlight;
  final VoidCallback? onTap;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = highlight
        ? (dark ? AppColors.darkCard : const Color(0xFFE5F1FF))
        : (dark ? AppColors.darkCard : Colors.white);
    final border = highlight
        ? (dark ? AppColors.primary.withValues(alpha: 0.35) : const Color(0xFF9CCBFF))
        : (dark ? Colors.white12 : const Color(0xFFE2EBF5));
    final shape = BorderRadius.circular(radius);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: shape,
        child: Container(
          height: height,
          padding: padding,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: shape,
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0B2848).withValues(alpha: dark ? 0.25 : 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// A small tinted tile or circle holding an icon. The tint is made from the
/// icon colour, so it stays readable in both themes (no fixed pastel square).
class PulseIconTile extends StatelessWidget {
  const PulseIconTile({
    super.key,
    required this.icon,
    this.size = 24,
    this.iconSize = 13,
    this.color = AppColors.primary,
    this.circle = false,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final Color color;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? 0.22 : 0.12),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(size / 4),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: dark ? Color.lerp(color, Colors.white, 0.35) : color,
      ),
    );
  }
}
