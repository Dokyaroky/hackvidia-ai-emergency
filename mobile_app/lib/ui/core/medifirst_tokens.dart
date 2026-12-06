import 'package:flutter/material.dart';

/// Medifirst Design Tokens — aligned strictly with Figma CONCEPTING `colpal`
/// (#9F0608 Crimson · #246F8A / #5FABC6 Medical Teal · #D00B0B Alert · #0ED00B Live Dot).
abstract final class MedifirstColors {
  static const Color bgCanvas = Color(0xFFFFFFFF);
  static const Color bgSurface = Color(0xFFFFFFFF);
  static const Color neutralCard = Color(0xFFF0F0F0);
  static const Color borderDefault = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);

  // Figma Primary Brand Colors (`colpal`)
  static const Color brandCrimson = Color(0xFF9F0608);
  static const Color brandCrimsonDark = Color(0xFF4A0500);
  static const Color brandPrimary = Color(0xFF246F8A); // Medical Teal
  static const Color brandHover = Color(0xFF1B576D);
  static const Color brandTealLight = Color(0xFF5FABC6);
  static const Color brandSoft = Color(0xFFE6F4F9);
  static const Color brandSoftBorder = Color(0xFFB5DCE9);

  // Emergency SOS crimson / red
  static const Color emergencyRed = Color(0xFFD00B0B);
  static const Color emergencyHover = Color(0xFF9F0608);
  static const Color emergencySoft = Color(0xFFFEE2E2);
  static const Color emergencyBorder = Color(0xFFFECACA);
  static const Color emergencyDarkText = Color(0xFF7F1D1D);

  // Safe / Connected status green (WCAG-safe text + vivid Figma dot)
  static const Color safeDotGreen = Color(0xFF0ED00B);
  static const Color safeGreen = Color(0xFF15803D);
  static const Color safeSoft = Color(0xFFDCFCE7);
  static const Color safeBorder = Color(0xFFBBF7D0);

  // Warning / Golden Window amber
  static const Color warningAmber = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color warningBorder = Color(0xFFFDE68A);

  // Typography neutrals (Figma #1A1A1A / #A6A6A6)
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF334155);
  static const Color textMuted = Color(0xFF64748B);
  static const Color darkSurface = Color(0xFF1A1A1A);

  // Signature Figma Crimson -> Teal gradient (Bottom Nav, Section Dividers, Progress Bars)
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[
      Color(0xFF9F0608),
      Color(0xFF6E214F),
      Color(0xFF246F8A),
    ],
  );
}

abstract final class MedifirstRadius {
  static const double card = 16;
  static const double control = 14;
  static const double pill = 999;
}
