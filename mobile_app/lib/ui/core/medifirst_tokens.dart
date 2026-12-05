import 'package:flutter/material.dart';

/// Medifirst Design Tokens — aligned with FigCraft 100/100 WCAG AA/AAA audit.
abstract final class MedifirstColors {
  static const Color bgCanvas = Color(0xFFF8FAFC);
  static const Color bgSurface = Color(0xFFFFFFFF);
  static const Color borderDefault = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);

  // Darkened medical sky blue for WCAG AA/AAA contrast with white text
  static const Color brandPrimary = Color(0xFF0369A1);
  static const Color brandHover = Color(0xFF075985);
  static const Color brandSoft = Color(0xFFE0F2FE);
  static const Color brandSoftBorder = Color(0xFFBAE6FD);

  // Emergency SOS crimson
  static const Color emergencyRed = Color(0xFFDC2626);
  static const Color emergencyHover = Color(0xFFB91C1C);
  static const Color emergencySoft = Color(0xFFFEE2E2);
  static const Color emergencyBorder = Color(0xFFFECACA);
  static const Color emergencyDarkText = Color(0xFF7F1D1D);

  // Safe / Responder verified emerald
  static const Color safeGreen = Color(0xFF15803D);
  static const Color safeSoft = Color(0xFFDCFCE7);
  static const Color safeBorder = Color(0xFFBBF7D0);

  // Warning / Golden Window amber
  static const Color warningAmber = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color warningBorder = Color(0xFFFDE68A);

  // Typography neutrals
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF334155);
  static const Color textMuted = Color(0xFF475569);
  static const Color darkSurface = Color(0xFF0F172A);
}

abstract final class MedifirstRadius {
  static const double card = 16;
  static const double control = 12;
  static const double pill = 999;
}
