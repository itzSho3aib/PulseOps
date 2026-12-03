import 'dart:math' as math;
import 'dart:ui';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:flutter/material.dart';

enum GlassLevel {
  subtle, // Glass 01: Secondary items, subtle backings
  medium, // Glass 02: Primary cards, sidebars, drawer panels
  strong, // Glass 03: Floating navigation, sticky headers
  hero, // Glass 04: Refractive Hero, AI workspace, Queue Ticket
  pill, // Floating Action Pills, Segmented Tabs
}

/// Nuvio-grade Refractive Liquid Glass Container
class PulseLiquidGlass extends StatefulWidget {
  final Widget child;
  final GlassLevel level;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final VoidCallback? onTap;
  final bool enableHover;
  final Color? customGlowColor;
  final Gradient? customBorderGradient;
  /// If null, blurs selectively based on level and animation settings.
  /// Subtle / Medium cards use optimized fake glass by default to guarantee 60fps in lists.
  final bool? enableBlur;

  const PulseLiquidGlass({
    super.key,
    required this.child,
    this.level = GlassLevel.medium,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.borderRadius = 22,
    this.onTap,
    this.enableHover = true,
    this.customGlowColor,
    this.customBorderGradient,
    this.enableBlur,
  });

  @override
  State<PulseLiquidGlass> createState() => _PulseLiquidGlassState();
}

class _PulseLiquidGlassState extends State<PulseLiquidGlass> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    // Optical blur tuning: Floating nav (strong/pill) & hero modal sheets retain high-fidelity blur,
    // while list cards use hardware-accelerated translucent sheen for 60fps scroll.
    final bool shouldApplyBlur = (widget.enableBlur ?? !reduceMotion);

    // True Glass Optical Properties
    double blurSigma;
    Color glassBaseColor;
    double borderWidth;
    List<BoxShadow> shadows;
    List<Color> borderGradientColors;

    switch (widget.level) {
      case GlassLevel.subtle:
        blurSigma = 7;
        // Translucent in both themes: an almost opaque fill reads as a flat
        // card, not glass. Dark keeps a slight navy tint so it does not turn
        // grey over the background.
        glassBaseColor = isDark
            ? const Color(0x660B1220)
            : Colors.white.withValues(alpha: 0.38);
        borderWidth = 1.0;
        borderGradientColors = isDark
            ? [const Color(0xFF262626), const Color(0xFF141414)]
            : [const Color(0xFFE4F0FA), const Color(0xFFEDF6FD)];
        shadows = [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.40)
                : const Color(0xFF2A6FA8).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ];
        break;

      case GlassLevel.medium:
        blurSigma = 10;
        glassBaseColor = isDark
            ? const Color(0x700B1220)
            : Colors.white.withValues(alpha: 0.42);
        borderWidth = 1.0;
        borderGradientColors = isDark
            ? [const Color(0xFF2A2A2A), const Color(0xFF171717)]
            : [const Color(0xFFE1EFFA), const Color(0xFFF3FAFF)];
        shadows = [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.55)
                : const Color(0xFF2A6FA8).withValues(alpha: 0.09),
            blurRadius: _isHovered ? 24 : 18,
            offset: const Offset(0, 7),
          ),
        ];
        break;

      case GlassLevel.strong:
        blurSigma = 12;
        glassBaseColor = isDark
            ? const Color(0x780B1220)
            : Colors.white.withValues(alpha: 0.48);
        borderWidth = 1.2;
        borderGradientColors = isDark
            ? [const Color(0xFF333333), const Color(0xFF1F1F1F)]
            : [const Color(0xFFD8EAF8), const Color(0xFFEFF8FE)];
        shadows = [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.60)
                : const Color(0xFF1F5F97).withValues(alpha: 0.10),
            blurRadius: 26,
            offset: const Offset(0, 8),
          ),
        ];
        break;

      case GlassLevel.hero:
        blurSigma = 14;
        glassBaseColor = isDark
            ? const Color(0x780B1220)
            : Colors.white.withValues(alpha: 0.48);
        borderWidth = 1.4;
        borderGradientColors = isDark
            ? [
                const Color(0xFF409CFF).withOpacity(0.4),
                const Color(0xFF262626),
              ]
            : [
                const Color(0xFF409CFF).withOpacity(0.35),
                const Color(0xFFDCEFFA),
              ];
        shadows = [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.65)
                : const Color(0xFF1F5F97).withValues(alpha: 0.10),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ];
        break;

      case GlassLevel.pill:
        blurSigma = 12;
        glassBaseColor = isDark
            ? const Color(0x780F1729)
            : Colors.white.withValues(alpha: 0.45);
        borderWidth = 1.0;
        borderGradientColors = isDark
            ? [const Color(0xFF262626), const Color(0xFF141414)]
            : [const Color(0xFFE4F0FA), const Color(0xFFF1F9FE)];
        shadows = [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.40)
                : const Color(0xFF2A6FA8).withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ];
        break;
    }

    // Outer Container for Hardware-Accelerated Bevel Specular Border
    Widget container = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        gradient:
            widget.customBorderGradient ??
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: borderGradientColors,
            ),
        boxShadow: shadows,
      ),
      padding: EdgeInsets.all(borderWidth),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          math.max(0, widget.borderRadius - borderWidth),
        ),
        child: () {
          final contentStack = Stack(
            alignment: Alignment.center,
            children: [
              // Liquid Translucent Base Color
              Positioned.fill(child: Container(color: glassBaseColor)),

              // Top Lens Specular Sheen (Optical Reflection Glare)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 48,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withOpacity(isDark ? 0.18 : 0.42),
                          Colors.white.withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Actual Child Content (Centered)
              Center(
                child: Padding(
                  padding: widget.padding ?? const EdgeInsets.all(22),
                  child: widget.child,
                ),
              ),
            ],
          );

          if (shouldApplyBlur) {
            // Same liquid-glass renderer as the dock, so cards refract the way
            // the dock does on device instead of only blurring the backdrop.
            // Where the platform cannot run the shader the package falls back
            // to its blurred FakeGlass, which still reads as glass.
            return LiquidGlassLayer(
              settings: LiquidGlassSettings.ios27Regular(
                brightness: Theme.of(context).brightness,
                // Keeps the per-level blur tuning (7 for list cards up to 14
                // for hero sheets) instead of one flat value for everything.
                frost: blurSigma,
              ),
              child: contentStack,
            );
          }
          return contentStack;
        }(),
      ),
    );

    if (widget.margin != null) {
      container = Padding(padding: widget.margin!, child: container);
    }

    // Smooth Spring Scale & Hover Response
    final scale = _isPressed
        ? 0.985
        : (_isHovered && widget.enableHover ? 1.012 : 1.0);
    final animated = AnimatedScale(
      scale: scale,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: container,
    );

    final mouseRegion = MouseRegion(
      onEnter: (_) {
        if (widget.enableHover) setState(() => _isHovered = true);
      },
      onExit: (_) {
        if (widget.enableHover) setState(() => _isHovered = false);
      },
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: animated,
    );

    // Only participate in the gesture arena when this glass actually handles a
    // tap. An opaque GestureDetector with a null onTap still wins the arena and
    // makes parent InkWells (assistant suggestion chips, cards) appear dead.
    if (widget.onTap == null) {
      return mouseRegion;
    }

    return MouseRegion(
      onEnter: (_) {
        if (widget.enableHover) setState(() => _isHovered = true);
      },
      onExit: (_) {
        if (widget.enableHover) setState(() => _isHovered = false);
      },
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onTap,
        child: animated,
      ),
    );
  }
}

class _LiquidGlassScope extends InheritedWidget {
  const _LiquidGlassScope({required super.child});

  @override
  bool updateShouldNotify(covariant InheritedWidget oldWidget) => false;
}

/// Dynamic Animated Aurora Mesh Background (Living Liquid Mesh behind the Glass)
class LiquidGlassBackground extends StatelessWidget {
  final Widget child;

  const LiquidGlassBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (context.dependOnInheritedWidgetOfExactType<_LiquidGlassScope>() !=
        null) {
      // If already within an active LiquidGlassBackground (e.g. from MainShellScreen),
      // seamlessly pass through to avoid redundant animation tickers and layered solid backdrops.
      return child;
    }
    return _LiquidGlassBackgroundImpl(child: child);
  }
}

class _LiquidGlassBackgroundImpl extends StatelessWidget {
  final Widget child;

  const _LiquidGlassBackgroundImpl({required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return _LiquidGlassScope(
      child: Stack(
        children: [
          // Reference soft clinical-blue canvas in light, pure OLED black in dark
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF000000)
                    : const Color(0xFFF2F9FE),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? [const Color(0xFF000000), const Color(0xFF000000)]
                      : [
                          const Color(0xFFDFF1FE),
                          const Color(0xFFEEF8FF),
                          const Color(0xFFF6FBFF),
                        ],
                  stops: isDark ? null : const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),

          // Airy teal aurora top-left
          Positioned(
            top: -150,
            left: -110,
            child: IgnorePointer(
              child: Container(
                width: 420,
                height: 420,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      (isDark
                              ? const Color(0xFF0A84FF)
                              : const Color(0xFF409CFF))
                          .withOpacity(isDark ? 0.14 : 0.24),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Soft blue glow top-right (reference hospital halo)
          Positioned(
            top: -90,
            right: -90,
            child: IgnorePointer(
              child: Container(
                width: 380,
                height: 380,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      (isDark
                              ? const Color(0xFF2563EB)
                              : const Color(0xFF6FBBF5))
                          .withOpacity(isDark ? 0.14 : 0.28),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Faint cyan wash near the lower third
          Positioned(
            bottom: -160,
            left: 40,
            right: 40,
            child: IgnorePointer(
              child: Container(
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF9CCBFF)
                          .withOpacity(isDark ? 0.08 : 0.18),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Foreground application content
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}
