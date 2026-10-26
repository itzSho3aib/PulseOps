import 'package:flutter/material.dart';

/// PulseOps Universal Design Tokens (2026 Edition)
/// Defines strict, coherent scales for spacing, border radiuses, elevation, and typography.
class AppTokens {
  AppTokens._();

  // ==========================================
  // 1. SPACING & PADDING SCALE (4px Base Grid)
  // ==========================================
  static const double space2 = 2.0;
  static const double space4 = 4.0;
  static const double space6 = 6.0;
  static const double space8 = 8.0;
  static const double space10 = 10.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;
  static const double space40 = 40.0;
  static const double space48 = 48.0;

  // ==========================================
  // 2. CORNER RADII SCALE (Consistent across components)
  // ==========================================
  /// 8px: Minimal chips, sub-tags, micro badges
  static const double radiusSm = 8.0;

  /// 12px: Standard badges, input fields, dropdowns, small buttons
  static const double radiusMd = 12.0;

  /// 16px: Standard buttons, alerts, bottom sheet action strips
  static const double radiusLg = 16.0;

  /// 20px: Primary clinical cards, list items, hero widgets
  static const double radiusCard = 20.0;

  /// 28px: Floating bottom dock, top-level modal dialogs
  static const double radiusDock = 28.0;

  /// 999px: Full pill shapes (status indicators, search bars)
  static const double radiusFull = 999.0;

  // ==========================================
  // 3. SAFE BOTTOM PADDING (For Floating Dock clearance)
  // ==========================================
  /// Height of the floating dock container
  static const double dockHeight = 72.0;

  /// Generous bottom scroll padding to guarantee content is never occluded
  static const double screenBottomClearance = 160.0;

  // ==========================================
  // 4. ANIMATION DURATIONS & CURVES
  // ==========================================
  static const Duration durationFast = Duration(milliseconds: 150);
  static const Duration durationNormal = Duration(milliseconds: 250);
  static const Duration durationSlow = Duration(milliseconds: 400);

  static const Curve curveSpring = Curves.easeOutCubic;
  static const Curve curveEnter = Curves.easeOutQuart;
  static const Curve curveExit = Curves.easeInCubic;

  // ==========================================
  // 5. TYPOGRAPHY WEIGHT SCALE (Normalized)
  // ==========================================
  /// Replaces excessive w900 calls with refined, readable weights:
  /// - Display & Super-Headers: w800
  /// - Headings & Section Titles: w700
  /// - Card Titles & Key Metrics: w600
  /// - Body text: w500
  /// - Secondary labels & Captions: w400 / w500
  static const FontWeight weightDisplay = FontWeight.w800;
  static const FontWeight weightHeading = FontWeight.w700;
  static const FontWeight weightTitle = FontWeight.w600;
  static const FontWeight weightBody = FontWeight.w500;
  static const FontWeight weightRegular = FontWeight.w400;
}
