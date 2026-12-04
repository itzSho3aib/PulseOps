import 'dart:ui' show ImageFilter;
import 'package:flutter/cupertino.dart' show CupertinoTheme, CupertinoThemeData;
import 'package:flutter/material.dart';
import '../../../core/widgets/glass/ai_robot_icon.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import '../../../core/widgets/glass/loupe_tab_bar.dart';

/// One tab in the dock.
class DockItem {
  final String title;
  final IconData icon;
  final String? badge;

  final bool robot;
  const DockItem({required this.title, required this.icon, this.badge, this.robot = false});
}

/// Floating bottom dock built on liquid_glass_renderer, as in the reel: a
/// glass capsule in a [LiquidGlassLayer], inside a [LiquidGlassBlendGroup] so
/// other glass shapes can melt into it. The selection is a loupe that follows
/// the finger and magnifies the icon under it (the package's own LoupeTabBar
/// example, copied into core/widgets/glass).
///
/// Real refraction needs Flutter 3.47+, Impeller and Flutter GPU switched on
/// (EnableFlutterGPU in AndroidManifest.xml). Where that is missing the
/// package draws a blurred FakeGlass instead, so the dock still works.
class LiquidGlassDock extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final visible = items.length > 5 ? items.sublist(0, 5) : items;
    final n = visible.length;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // The bar lays tabs out left to right, so in Arabic they are reversed here
    // and the indexes are mapped back.
    int visualOf(int logical) => rtl ? n - 1 - logical : logical;
    final tabs = [
      for (var v = 0; v < n; v++)
        BottomBarTab(
          icon: visible[rtl ? n - 1 - v : v].icon,
          label: visible[rtl ? n - 1 - v : v].title,
          iconBuilder: visible[rtl ? n - 1 - v : v].robot
              ? (c, f) => Center(child: AiRobotIcon(color: c, foreground: f, size: 26))
              : null,
        ),
    ];
    final screenWidth = MediaQuery.of(context).size.width;
    final hPadding = screenWidth < 360 ? 10.0 : 16.0;
    final maxWidth = screenWidth > hPadding * 2 ? screenWidth - hPadding * 2 : screenWidth;
    final width = maxWidth < 390 ? maxWidth : 390.0;
    // The bar follows the app theme that is showing, not the phone's setting.
    final brightness = Theme.of(context).brightness;
    final dark = brightness == Brightness.dark;
    final accent = dark ? const Color(0xFF4DA3FF) : const Color(0xFF0A6FE8);

    final bar = Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1.0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(left: hPadding, right: hPadding, bottom: 12),
          child: SizedBox(
            width: width,
            child: CupertinoTheme(
              data: CupertinoThemeData(brightness: brightness),
              child: Stack(
                children: [
                  // A light base under the glass in light mode, so it never
                  // reads as a dark bar whatever is behind it.
                  // Frosted body, same on every screen: blurred content shows
                  // softly through, with a dark translucent fill and a thin rim.
                  if (dark)
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(33),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0x8C0B0F14),
                              borderRadius: BorderRadius.circular(33),
                              border: Border.all(
                                color: const Color(0x1FFFFFFF),
                                width: 0.8,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (!dark)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          // Light base so the bar never reads dark, but thin
                          // enough that the glass refraction still shows.
                          color: const Color(0x5CFFFFFF),
                          borderRadius: BorderRadius.circular(33),
                        ),
                      ),
                    ),
                  LiquidGlassLayer(
              settings: LiquidGlassSettings.ios27Regular(brightness: brightness),
              // Without this the glass uses the PHONE's brightness, not the app's.
              defaultAppearance: LiquidGlassAppearance.ios27Regular(brightness: brightness),
              child: LiquidGlassBlendGroup(
                blend: 24,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: LoupeTabBar(
                    tabs: tabs,
                    selectedIndex: visualOf(selectedIndex.clamp(0, n - 1)),
                    tint: accent,
                    tintBrightness: brightness,
                    externalPosition: dragIndex,
                    externalMap: rtl ? (v) => (n - 1) - v : null,
                    height: 66,
                    shadows: const [
                      BoxShadow(color: Color(0x24000000), offset: Offset(0, 8), blurRadius: 24),
                    ],
                    onSelected: (v) => onItemTapped(visualOf(v)),
                  ),
                ),
              ),
            ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    // Reel-exact: no scrim band behind the bar, just the glass.
    return bar;
  }
}
