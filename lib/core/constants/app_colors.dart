import 'package:flutter/material.dart';

class AppColors {
  // 2026 PulseOps Master Palette (OLED Black + Clinical Teal & Slate)
  static const Color navy = Color(0xFF0B2848); // Deep Slate Navy (Typography / Headers in Light mode)
  static const Color navyDeep = Color(0xFF06182C);
  static const Color navyMid = Color(0xFF133256);
  static const Color navyRoyal = Color(0xFF1A4574);
  static const Color navyBright = Color(0xFF0FA3A3); // Pulse Teal
  static const Color navySoft = Color(0xFFEAF3FC);

  static const Color pulseBlue = Color(0xFF2F6FE4);
  static const Color electricCyan = Color(0xFF14B8B0);
  static const Color pulseTeal = Color(0xFF0FA3A3);
  static const Color deepNavy = Color(0xFF0A0A0A);
  static const Color midnight = Color(0xFF000000); // Pure OLED Black
  static const Color softIce = Color(0xFFF3F9FE);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color aqua = Color(0xFF14B8B0);

  // Brand Primary & Accents
  static const Color primary = Color(0xFF0FA3A3); // Pulse Teal
  static const Color primaryLight = Color(0xFF14B8B0);
  static const Color primaryDark = Color(0xFF0B8F8A);

  static const Color cyan = electricCyan;
  static const Color cyanLight = Color(0xFF86E7E2);
  static const Color cyanDark = Color(0xFF0B8F8A);

  static const Color blue = pulseBlue;
  static const Color indigo = Color(0xFF4F46E5);
  static const Color emerald = Color(0xFF10B981);
  static const Color amber = Color(0xFFF59E0B);
  static const Color purple = Color(0xFF8B5CF6);

  // Pure OLED Black Dark Theme Backgrounds & Glass
  static const Color darkBg = Color(0xFF000000); // 100% OLED Black
  static const Color darkSurface = Color(0xFF000000); // 100% OLED Black
  static const Color darkCard = Color(0xFF0D0D0D); // Refined Ultra-Dark Card
  static const Color darkCardHover = Color(0xFF171717); // Subtle Card Hover
  static const Color darkBorder = Color(0x26FFFFFF); // 15% White Specular Border
  static const Color darkBorderMuted = Color(0x14FFFFFF); // 8% White Border
  static const Color darkGlow = Color(0x1F14B8B0); // Gentle Teal Ambient Glow

  // Light Theme Backgrounds (Reference soft blue canvas + white cards)
  static const Color lightBg = Color(0xFFF2F8FE);
  static const Color lightSurface = Colors.white;
  static const Color lightCard = Colors.white;
  static const Color lightCardHover = Color(0xFFF4FBFF);
  static const Color lightBorder = Color(0xFFDCEAF7);
  static const Color lightBorderMuted = Color(0xFFEDF5FC);
  static const Color lightGlow = Color(0x1F14B8B0);

  // Text Colors
  static const Color textDarkPrimary = Color(0xFFF8FAFC);
  static const Color textDarkSecondary = Color(0xFF94A3B8);
  static const Color textDarkMuted = Color(0xFF64748B);

  static const Color textLightPrimary = Color(0xFF0B2848);
  static const Color textLightSecondary = Color(0xFF475569);
  static const Color textLightMuted = Color(0xFF64748B);

  // Semantic Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF2F6FE4);
  static const Color infoLight = Color(0xFFE8F1FF);

  // Overlay & Glass
  static const Color glassDark = Color(0xDD000000);
  static const Color glassLight = Color(0xF2FFFFFF);

  // Ergonomic Color Aliases
  static const Color teal = Color(0xFF0FA3A3);
  static const Color rose = Color(0xFFF43F5E);
  static const Color sky = Color(0xFF2F6FE4);
  static const Color charcoal = Color(0xFF0F172A);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate600 = Color(0xFF475569);
  static const Color slate700 = Color(0xFF334155);
}
