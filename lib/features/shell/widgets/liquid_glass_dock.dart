import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// One tab in the dock.
class DockItem {
  final String title;
  final IconData icon;
  final String? badge;

  const DockItem({required this.title, required this.icon, this.badge});
}

/// Floating bottom dock drawn as glass: it blurs and brightens what is behind
/// it, has a thin light edge, and the selected tab is a small glass bubble that
/// slides to the tapped tab. Pure Flutter (BackdropFilter), so it needs no
/// Flutter GPU and works on every phone.
class LiquidGlassDock extends StatelessWidget {
  final List<DockItem> items;
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;
  final bool isDark;

  const LiquidGlassDock({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onItemTapped,
    required this.isDark,
  });

  static const double _height = 66;
  static const double _radius = 33;
  static const double _inset = 6;

  @override
  Widget build(BuildContext context) {
    final visible = items.length > 5 ? items.sublist(0, 5) : items;
    final index = selectedIndex.clamp(0, visible.length - 1);
    final screenWidth = MediaQuery.of(context).size.width;
    final hPadding = screenWidth < 360 ? 10.0 : 16.0;
    final maxWidth = screenWidth > hPadding * 2
        ? screenWidth - hPadding * 2
        : screenWidth;
    final ideal = (visible.length * 68.0 + 24.0).clamp(160.0, 390.0);
    final width = maxWidth < ideal ? maxWidth : ideal;
    final itemWidth = (width - _inset * 2) / visible.length;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final slot = isRtl ? visible.length - 1 - index : index;

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1.0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(left: hPadding, right: hPadding, bottom: 12),
          child: SizedBox(
            width: width,
            height: _height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_radius),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.22),
                    blurRadius: 36,
                    spreadRadius: -2,
                    offset: const Offset(0, 16),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.10),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_radius),
                child: BackdropFilter(
                  // Blur, then boost colour a little so the glass looks alive.
                  filter: ImageFilter.compose(
                    outer: const ColorFilter.matrix(_saturate),
                    inner: ImageFilter.blur(sigmaX: 34, sigmaY: 34, tileMode: TileMode.mirror),
                  ),
                  child: CustomPaint(
                    foregroundPainter: _GlassEdgePainter(
                      isDark: isDark,
                      radius: _radius,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: isDark
                              ? [
                                  Colors.white.withValues(alpha: 0.20),
                                  const Color(0xFF0B1220).withValues(alpha: 0.38),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.62),
                                  const Color(0xFFC9D6E6).withValues(alpha: 0.34),
                                ],
                        ),
                      ),
                      child: Stack(
                        children: [
                          // The sliding glass bubble behind the selected tab.
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 320),
                            curve: Curves.easeOutBack,
                            left: _inset + slot * itemWidth,
                            top: 5,
                            bottom: 5,
                            width: itemWidth,
                            child: _Bubble(isDark: isDark),
                          ),
                          Positioned.fill(
                           child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: _inset,
                            ),
                            child: Row(
                              children: [
                                for (var i = 0; i < visible.length; i++)
                                  Expanded(
                                    child: _DockButton(
                                      item: visible[i],
                                      selected: i == index,
                                      isDark: isDark,
                                      onTap: () {
                                        if (i != index) {
                                          HapticFeedback.selectionClick();
                                        }
                                        onItemTapped(i);
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const List<double> _saturate = [
    1.75, -0.45, -0.30, 0, 0, //
    -0.25, 1.55, -0.30, 0, 0, //
    -0.25, -0.45, 1.70, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}

/// The selection: a clear glass lens. It re-blurs and brightens what is under
/// it, has a bright rim, a soft inner glow at the bottom and a small
/// specular highlight on top, so it reads as glass and not a white pill.
class _Bubble extends StatelessWidget {
  final bool isDark;
  const _Bubble({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(28);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.16),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.compose(
            outer: const ColorFilter.matrix(_lift),
            inner: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          ),
          child: CustomPaint(
            foregroundPainter: _LensPainter(isDark: isDark),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? [
                          Colors.white.withValues(alpha: 0.16),
                          Colors.white.withValues(alpha: 0.05),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.30),
                          Colors.white.withValues(alpha: 0.08),
                        ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Slightly brighter and more saturated than the dock behind it.
  static const List<double> _lift = [
    1.25, -0.10, -0.05, 0, 14, //
    -0.05, 1.20, -0.05, 0, 14, //
    -0.05, -0.10, 1.25, 0, 14, //
    0, 0, 0, 1, 0,
  ];
}

class _LensPainter extends CustomPainter {
  final bool isDark;
  const _LensPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect.deflate(0.5), Radius.circular(size.height / 2));
    // Rim: bright top, faint sides, medium bottom.
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.75 : 1.0),
            Colors.white.withValues(alpha: isDark ? 0.10 : 0.35),
            Colors.white.withValues(alpha: isDark ? 0.45 : 0.85),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );
    // Inner glow along the bottom.
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawRRect(
      rr.shift(const Offset(0, -2.5)).inflate(0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
        ..color = Colors.white.withValues(alpha: isDark ? 0.22 : 0.55),
    );
    canvas.restore();
    // Specular highlight on the upper half.
    final hl = Rect.fromLTWH(size.width * 0.22, 3.5, size.width * 0.56, size.height * 0.26);
    canvas.drawRRect(
      RRect.fromRectAndRadius(hl, Radius.circular(hl.height / 2)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.40 : 0.85),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(hl),
    );
  }

  @override
  bool shouldRepaint(_LensPainter old) => old.isDark != isDark;
}

class _DockButton extends StatefulWidget {
  final DockItem item;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _DockButton({
    required this.item,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_DockButton> createState() => _DockButtonState();
}

class _DockButtonState extends State<_DockButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final active = isDark ? const Color(0xFF4DA3FF) : const Color(0xFF0A6FE8);
    final inactive = isDark
        ? Colors.white.withValues(alpha: 0.72)
        : const Color(0xFF3B4A63);
    final color = widget.selected ? active : inactive;
    final icon = Icon(widget.item.icon, size: 21, color: color);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            widget.item.badge != null
                ? Badge(
                    label: Text(
                      widget.item.badge!,
                      style: const TextStyle(
                        fontSize: 7.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    textColor: Colors.white,
                    backgroundColor: widget.item.badge == 'LIVE'
                        ? const Color(0xFFE5484D)
                        : active,
                    child: icon,
                  )
                : icon,
            const SizedBox(height: 4),
            Text(
              widget.item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                height: 1.0,
                fontWeight: widget.selected ? FontWeight.bold : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thin light edge: bright at the top-left, soft at the bottom-right, like
/// light catching the rim of real glass.
class _GlassEdgePainter extends CustomPainter {
  final bool isDark;
  final double radius;

  const _GlassEdgePainter({required this.isDark, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.6);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.55 : 0.95),
          Colors.white.withValues(alpha: isDark ? 0.06 : 0.25),
          Colors.white.withValues(alpha: isDark ? 0.30 : 0.70),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
    // Inner highlight: a second, fainter rim just inside the first.
    final inner = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(2.6),
      Radius.circular(radius - 2),
    );
    canvas.drawRRect(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.28 : 0.75),
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: isDark ? 0.10 : 0.30),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassEdgePainter old) =>
      old.isDark != isDark || old.radius != radius;
}
