import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppGradients {
  // 2026 PulseOps Reference Gradients (soft clinical blue + teal action)
  static const LinearGradient primary = LinearGradient(
    colors: [Color(0xFF0A84FF), Color(0xFF0A84FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient navy = LinearGradient(
    colors: [AppColors.navyDeep, AppColors.navy, AppColors.navyRoyal],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accent = LinearGradient(
    colors: [Color(0xFF409CFF), Color(0xFF2F6FE4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient ai = LinearGradient(
    colors: [Color(0xFF2F6FE4), Color(0xFF409CFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient calmClinical = LinearGradient(
    colors: [Color(0xFF409CFF), Color(0xFF2F8FE4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkSurface = LinearGradient(
    colors: [Color(0xD90A0A0A), Color(0xF2000000)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient lightSurface = LinearGradient(
    colors: [Color(0xF2FFFFFF), Color(0xD9F3F9FE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Refractive Liquid Glass Border Gradients (teal specular)
  static const LinearGradient refractiveBorderDark = LinearGradient(
    colors: [
      Color(0x99FFFFFF), // Specular light highlight top-left
      Color(0x660A84FF), // Teal glare
      Color(0x261E3A6E), // Subtle navy fade
      Color(0x05061B33), // Dark transparency bottom-right
    ],
    stops: [0.0, 0.35, 0.75, 1.0],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient refractiveBorderLight = LinearGradient(
    colors: [
      Colors.white,
      Color(0x660A84FF),
      Color(0x260A2A4A),
      Color(0x10000000),
    ],
    stops: [0.0, 0.4, 0.8, 1.0],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Status Badges & Accents
  static const LinearGradient activeBadge = LinearGradient(
    colors: [Color(0xFF059669), Color(0xFF10B981)],
  );

  static const LinearGradient waitingBadge = LinearGradient(
    colors: [Color(0xFFD97706), Color(0xFFF59E0B)],
  );

  static const LinearGradient emerald = LinearGradient(
    colors: [Color(0xFF059669), Color(0xFF10B981)],
  );

  static const LinearGradient purple = LinearGradient(
    colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
  );

  static const LinearGradient rose = LinearGradient(
    colors: [Color(0xFFE11D48), Color(0xFFF43F5E)],
  );

  static const LinearGradient cyan = LinearGradient(
    colors: [Color(0xFF0A84FF), Color(0xFF0A84FF)],
  );

  // Aliases for compatibility
  static const LinearGradient primaryHeader = primary;
  static const LinearGradient primaryButton = primary;
  static const LinearGradient glassBorder = refractiveBorderDark;
  static const LinearGradient tealCyan = accent;
  static const LinearGradient warmFlame = rose;
  static const LinearGradient purpleViolet = purple;
}
