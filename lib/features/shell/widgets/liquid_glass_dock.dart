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
                    color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.18),
                    blurRadius: 30,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_radius),
                child: BackdropFilter(
                  // Blur, then boost colour a little so the glass looks alive.
                  filter: ImageFilter.compose(
                    outer: const ColorFilter.matrix(_saturate),
                    inner: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                  ),
                  child: CustomPaint(
                    foregroundPainter: _GlassEdgePainter(
                      isDark: isDark,
                      radius: _radius,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark
                              ? [
                                  Colors.white.withValues(alpha: 0.16),
                                  Colors.white.withValues(alpha: 0.05),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.55),
                                  Colors.white.withValues(alpha: 0.22),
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
    1.35, -0.18, -0.17, 0, 0, //
    -0.12, 1.29, -0.17, 0, 0, //
    -0.12, -0.18, 1.30, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}

class _Bubble extends StatelessWidget {
  final bool isDark;
  const _Bubble({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [
                  Colors.white.withValues(alpha: 0.26),
                  Colors.white.withValues(alpha: 0.10),
                ]
              : [
                  Colors.white.withValues(alpha: 0.95),
                  Colors.white.withValues(alpha: 0.55),
                ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.30 : 0.9),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF2A6FA8)).withValues(
              alpha: isDark ? 0.30 : 0.14,
            ),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
    );
  }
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
    final active = isDark ? const Color(0xFF2DD4CF) : const Color(0xFF0B7F8A);
    final inactive = isDark
        ? Colors.white.withValues(alpha: 0.62)
        : const Color(0xFF4A6182);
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
  }

  @override
  bool shouldRepaint(_GlassEdgePainter old) =>
      old.isDark != isDark || old.radius != radius;
}
