import 'package:flutter/material.dart';
import 'pulse_liquid_glass.dart';

class PulseGlassContainer extends StatelessWidget {
  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? customBorderColor;
  final Color? customBgColor;
  final double blur;
  final List<BoxShadow>? shadows;
  final VoidCallback? onTap;
  final GlassLevel level;

  const PulseGlassContainer({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.borderRadius = 22,
    this.customBorderColor,
    this.customBgColor,
    this.blur = 24,
    this.shadows,
    this.onTap,
    this.level = GlassLevel.medium,
  });

  @override
  Widget build(BuildContext context) {
    return PulseLiquidGlass(
      level: level,
      width: width,
      height: height,
      padding: padding,
      margin: margin,
      borderRadius: borderRadius,
      onTap: onTap,
      customGlowColor: customBorderColor,
      child: child,
    );
  }
}
