import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

/// One tab in the dock.
class DockItem {
  final String title;
  final IconData icon;
  final String? badge;

  const DockItem({required this.title, required this.icon, this.badge});
}

/// Floating bottom dock drawn as glass. The selected tab is a glass lens that
/// magnifies the icon under it. Put a finger on the dock and the lens follows
/// it, then settles on the nearest tab. The lens can also be driven from
/// outside ([dragIndex]) so it follows a page swipe. Pure Flutter
/// (BackdropFilter), so it needs no Flutter GPU and works on every phone.
class LiquidGlassDock extends StatefulWidget {
  final List<DockItem> items;
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;
  final bool isDark;

  /// Fractional tab index while a page swipe is in progress, else null.
  final ValueListenable<double?>? dragIndex;

  const LiquidGlassDock({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onItemTapped,
    required this.isDark,
    this.dragIndex,
  });

  @override
  State<LiquidGlassDock> createState() => _LiquidGlassDockState();
}

class _LiquidGlassDockState extends State<LiquidGlassDock>
    with TickerProviderStateMixin {
  static const double _height = 66;
  static const double _radius = 33;
  static const double _inset = 6;

  // Lens position in visual slots (0 = leftmost tab), driven by a spring.
  late final AnimationController _pos = AnimationController.unbounded(vsync: this);
  // 0 = resting lens, 1 = lifted lens (finger on the dock or page swipe).
  late final AnimationController _lift = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );

  bool _fingerDown = false;
  double _itemWidth = 60;
  bool _rtl = false;
  int _count = 1;

  int get _visibleCount => widget.items.length > 5 ? 5 : widget.items.length;

  double _slotOf(double logical) => _rtl ? (_count - 1) - logical : logical;
  int _logicalOf(int slot) => _rtl ? (_count - 1) - slot : slot;

  @override
  void initState() {
    super.initState();
    _count = _visibleCount;
    widget.dragIndex?.addListener(_onExternal);
  }

  @override
  void didUpdateWidget(LiquidGlassDock old) {
    super.didUpdateWidget(old);
    if (old.dragIndex != widget.dragIndex) {
      old.dragIndex?.removeListener(_onExternal);
      widget.dragIndex?.addListener(_onExternal);
    }
    if (old.selectedIndex != widget.selectedIndex && !_fingerDown) {
      _settle();
    }
  }

  @override
  void dispose() {
    widget.dragIndex?.removeListener(_onExternal);
    _pos.dispose();
    _lift.dispose();
    super.dispose();
  }

  bool _initialised = false;

  void _onExternal() {
    final v = widget.dragIndex?.value;
    if (v == null) {
      if (!_fingerDown) {
        _lift.reverse();
        _settle();
      }
      return;
    }
    _pos.stop();
    _pos.value = _slotOf(v);
    _lift.forward();
  }

  void _settle([double velocity = 0]) {
    final target = _slotOf(widget.selectedIndex.clamp(0, _count - 1).toDouble());
    _pos.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 380, damping: 26),
        _pos.value,
        target,
        velocity,
      ),
    );
  }

  double _slotAtX(double x) =>
      ((x - _inset) / _itemWidth - 0.5).clamp(0.0, _count - 1.0);

  void _dragStart(DragStartDetails d) {
    _fingerDown = true;
    HapticFeedback.selectionClick();
    _lift.forward();
    _pos.stop();
    _pos.value = _slotAtX(d.localPosition.dx);
  }

  void _dragUpdate(DragUpdateDetails d) {
    final slot = _slotAtX(d.localPosition.dx);
    final before = _pos.value.round();
    _pos.value = slot;
    if (slot.round() != before) HapticFeedback.selectionClick();
  }

  void _dragEnd(DragEndDetails d) {
    _fingerDown = false;
    final slot = _pos.value.round().clamp(0, _count - 1);
    final logical = _logicalOf(slot);
    _lift.reverse();
    _pos.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 380, damping: 26),
        _pos.value,
        slot.toDouble(),
        0,
      ),
    );
    if (logical != widget.selectedIndex) widget.onItemTapped(logical);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final visible = widget.items.length > 5 ? widget.items.sublist(0, 5) : widget.items;
    _count = visible.length;
    final screenWidth = MediaQuery.of(context).size.width;
    final hPadding = screenWidth < 360 ? 10.0 : 16.0;
    final maxWidth = screenWidth > hPadding * 2 ? screenWidth - hPadding * 2 : screenWidth;
    final ideal = (visible.length * 68.0 + 24.0).clamp(160.0, 390.0);
    final width = maxWidth < ideal ? maxWidth : ideal;
    _itemWidth = (width - _inset * 2) / visible.length;
    _rtl = Directionality.of(context) == TextDirection.rtl;
    if (!_initialised) {
      _initialised = true;
      _pos.value = _slotOf(widget.selectedIndex.clamp(0, _count - 1).toDouble());
    }
    final rowWidth = width - _inset * 2;

    Widget faces(int active, {required bool interactive}) {
      return Row(
        children: [
          for (var i = 0; i < visible.length; i++)
            Expanded(
              child: interactive
                  ? _DockButton(
                      item: visible[i],
                      selected: i == active,
                      isDark: isDark,
                      onTap: () {
                        if (i != widget.selectedIndex) HapticFeedback.selectionClick();
                        widget.onItemTapped(i);
                      },
                    )
                  : _TabFace(item: visible[i], selected: i == active, isDark: isDark),
            ),
        ],
      );
    }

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
            child: GestureDetector(
              onHorizontalDragStart: _dragStart,
              onHorizontalDragUpdate: _dragUpdate,
              onHorizontalDragEnd: _dragEnd,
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
                    filter: ImageFilter.compose(
                      outer: const ColorFilter.matrix(_saturate),
                      inner: ImageFilter.blur(sigmaX: 34, sigmaY: 34, tileMode: TileMode.mirror),
                    ),
                    child: CustomPaint(
                      foregroundPainter: _GlassEdgePainter(isDark: isDark, radius: _radius),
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
                        child: AnimatedBuilder(
                          animation: Listenable.merge([_pos, _lift]),
                          builder: (context, _) {
                            final pos = _pos.value;
                            final lift = Curves.easeOut.transform(_lift.value);
                            final nearest = _logicalOf(pos.round().clamp(0, _count - 1));
                            final grow = 5.0 * lift;
                            final lensLeft = _inset + pos * _itemWidth - grow;
                            final lensWidth = _itemWidth + grow * 2;
                            final lensTop = 5.0 - 2.5 * lift;
                            final lensHeight = _height - 2 * lensTop;
                            final zoom = 1.12 + 0.26 * lift;
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned(
                                  left: _inset,
                                  top: 0,
                                  width: rowWidth,
                                  height: _height,
                                  child: faces(nearest, interactive: true),
                                ),
                                Positioned(
                                  left: lensLeft,
                                  top: lensTop,
                                  width: lensWidth,
                                  height: lensHeight,
                                  child: IgnorePointer(
                                    child: _Lens(
                                      isDark: isDark,
                                      lift: lift,
                                      child: Transform.scale(
                                        scale: zoom,
                                        child: Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            Positioned(
                                              left: _inset - lensLeft,
                                              top: -lensTop,
                                              width: rowWidth,
                                              height: _height,
                                              child: faces(nearest, interactive: false),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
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
/// it, has a bright rim, a soft inner glow and a specular highlight, and it
/// shows a magnified copy of the tab under it (see [LiquidGlassDock]).
class _Lens extends StatelessWidget {
  final bool isDark;
  final double lift;
  final Widget child;
  const _Lens({required this.isDark, required this.lift, required this.child});

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(28);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: (isDark ? 0.40 : 0.16) + 0.10 * lift),
            blurRadius: 14 + 8 * lift,
            offset: Offset(0, 5 + 3 * lift),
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
                      ? [Colors.white.withValues(alpha: 0.16), Colors.white.withValues(alpha: 0.05)]
                      : [Colors.white.withValues(alpha: 0.30), Colors.white.withValues(alpha: 0.08)],
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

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

/// Icon and label of one tab. No gestures, so the lens can show a magnified
/// copy of it.
class _TabFace extends StatelessWidget {
  final DockItem item;
  final bool selected;
  final bool isDark;
  const _TabFace({required this.item, required this.selected, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final active = isDark ? const Color(0xFF4DA3FF) : const Color(0xFF0A6FE8);
    final inactive = isDark
        ? Colors.white.withValues(alpha: 0.72)
        : const Color(0xFF3B4A63);
    final color = selected ? active : inactive;
    final icon = Icon(item.icon, size: 21, color: color);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        item.badge != null
            ? Badge(
                label: Text(
                  item.badge!,
                  style: const TextStyle(fontSize: 7.5, fontWeight: FontWeight.bold),
                ),
                textColor: Colors.white,
                backgroundColor: item.badge == 'LIVE' ? const Color(0xFFE5484D) : active,
                child: icon,
              )
            : icon,
        const SizedBox(height: 4),
        Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10,
            height: 1.0,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: color,
          ),
        ),
      ],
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
        child: _TabFace(item: widget.item, selected: widget.selected, isDark: widget.isDark),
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
