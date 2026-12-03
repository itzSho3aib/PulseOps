import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

/// Lets the dock ask the pager to change tab with a slide.
class TabPagerController {
  _TabPagerState? _state;
  Future<void> goTo(int index) async => _state?._goTo(index);
}

/// Wraps the current tab page. Swipe sideways and the page follows the finger
/// while [dragIndex] tells the dock where the lens should be. Let go past a
/// third of the width (or flick) and the next tab slides in; otherwise the
/// page springs back. Tapping a dock tab slides the same way. The page being
/// left is drawn from a snapshot, because the router only keeps one live page.
class TabPager extends StatefulWidget {
  final Widget child;
  final int index;
  final int count;
  final ValueChanged<int> onChangeIndex;
  final ValueNotifier<double?> dragIndex;
  final TabPagerController controller;

  const TabPager({
    super.key,
    required this.child,
    required this.index,
    required this.count,
    required this.onChangeIndex,
    required this.dragIndex,
    required this.controller,
  });

  @override
  State<TabPager> createState() => _TabPagerState();
}

class _TabPagerState extends State<TabPager> with SingleTickerProviderStateMixin {
  final GlobalKey _boundary = GlobalKey();
  late final AnimationController _ac = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  )..addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });

  double _dx = 0;
  double _width = 1;
  double _height = 1;
  double _ratio = 1;
  bool _dragging = false;
  ui.Image? _snap;
  double _animFrom = 0;
  int _animSign = 0; // 0 = spring back, +1 / -1 = slide away with snapshot
  bool _snapPending = false;

  bool get _rtl => Directionality.of(context) == TextDirection.rtl;
  bool get _busy => _ac.isAnimating;

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
  }

  @override
  void dispose() {
    widget.controller._state = null;
    _snap?.dispose();
    _ac.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    if (_snapPending) return;
    _snapPending = true;
    try {
      final ro = _boundary.currentContext?.findRenderObject();
      if (ro is RenderRepaintBoundary) {
        final img = await ro.toImage(pixelRatio: _ratio * 0.8);
        _snap?.dispose();
        _snap = img;
      }
    } catch (_) {
      _snap = null;
    } finally {
      _snapPending = false;
    }
  }

  // Slide to [target] from a tab tap on the dock.
  Future<void> _goTo(int target) async {
    if (target == widget.index || target < 0 || target >= widget.count) return;
    if (_busy || _dragging) {
      widget.onChangeIndex(target);
      return;
    }
    await _capture();
    if (!mounted) return;
    final visualTarget = _rtl ? widget.count - 1 - target : target;
    final visualNow = _rtl ? widget.count - 1 - widget.index : widget.index;
    // Target to the right: content moves left (-1).
    final sign = visualTarget > visualNow ? -1 : 1;
    widget.onChangeIndex(target);
    _startSlide(sign, 0);
  }

  void _startSlide(int sign, double fromDx) {
    if (_snap == null) {
      setState(() => _dx = 0);
      return;
    }
    setState(() {
      _animSign = sign;
      _animFrom = fromDx;
      _dx = fromDx;
    });
    _ac.forward(from: 0);
  }

  void _startBack() {
    setState(() {
      _animSign = 0;
      _animFrom = _dx;
    });
    _ac.forward(from: 0);
  }

  void _finish() {
    setState(() {
      _dx = 0;
      _animSign = 0;
      _snap?.dispose();
      _snap = null;
    });
    widget.dragIndex.value = null;
  }

  int get _dirSign => _rtl ? 1 : -1;

  void _onStart(DragStartDetails d) {
    if (_busy) return;
    _dragging = true;
    _capture();
  }

  void _onUpdate(DragUpdateDetails d) {
    if (!_dragging) return;
    var delta = d.delta.dx;
    final frac = widget.index + _dirSign * (_dx + delta) / _width;
    if (frac < 0 || frac > widget.count - 1) delta *= 0.35; // edge resistance
    setState(() => _dx += delta);
    widget.dragIndex.value =
        (widget.index + _dirSign * _dx / _width).clamp(0.0, widget.count - 1.0);
  }

  void _onEnd(DragEndDetails d) {
    if (!_dragging) return;
    _dragging = false;
    final v = d.primaryVelocity ?? 0;
    final moved = _dx;
    final sign = moved >= 0 ? 1 : -1;
    final target = widget.index + _dirSign * sign;
    final valid = target >= 0 && target < widget.count;
    final far = moved.abs() > _width * 0.3;
    final flick = v.abs() > 700 && v.sign == moved.sign;
    if (valid && (far || flick) && _snap != null) {
      HapticFeedback.selectionClick();
      widget.dragIndex.value = null;
      widget.onChangeIndex(target);
      _startSlide(sign, moved);
    } else {
      widget.dragIndex.value = widget.index.toDouble();
      _startBack();
    }
  }

  @override
  Widget build(BuildContext context) {
    _ratio = MediaQuery.of(context).devicePixelRatio;
    return LayoutBuilder(
      builder: (context, cons) {
        _width = cons.maxWidth.isFinite ? cons.maxWidth : 1;
        _height = cons.maxHeight.isFinite ? cons.maxHeight : 1;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: _onStart,
          onHorizontalDragUpdate: _onUpdate,
          onHorizontalDragEnd: _onEnd,
          child: AnimatedBuilder(
            animation: _ac,
            builder: (context, _) {
              final t = Curves.easeOutCubic.transform(_ac.value);
              double liveOff = _dx;
              double? snapOff;
              if (_ac.isAnimating || (_animSign != 0 && _snap != null)) {
                if (_animSign == 0) {
                  liveOff = _animFrom * (1 - t);
                } else {
                  snapOff = _animFrom + (_animSign * _width - _animFrom) * t;
                  liveOff = snapOff - _animSign * _width;
                }
              }
              return ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Transform.translate(
                      offset: Offset(liveOff, 0),
                      child: RepaintBoundary(key: _boundary, child: widget.child),
                    ),
                    if (snapOff != null && _snap != null)
                      Transform.translate(
                        offset: Offset(snapOff, 0),
                        child: IgnorePointer(
                          child: RawImage(
                            image: _snap,
                            fit: BoxFit.fill,
                            width: _width,
                            height: _height,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
