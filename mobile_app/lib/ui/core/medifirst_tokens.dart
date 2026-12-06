import 'package:flutter/material.dart';

/// Exact Medifirst Figma (`CONCEPTING` colpal) Design System Tokens.
class MedifirstColors {
  MedifirstColors._();

  // Figma Signature Brand Palette
  static const Color brandCrimson = Color(0xFF9F0608);
  static const Color brandCrimsonDark = Color(0xFF4A0500);
  static const Color brandMidPlum = Color(0xFF6B1247);
  static const Color brandMidIndigo = Color(0xFF462A6A);
  static const Color brandPrimary = Color(0xFF246F8A); // Figma Medical Teal
  static const Color brandTealLight = Color(0xFF5FABC6); // Figma Sky Teal
  static const Color brandHover = Color(0xFF1A5469);
  static const Color brandSoft = Color(0xFFE7F3F7);
  static const Color brandSoftBorder = Color(0xFFB5D8E4);

  // Semantic Emergency / Status
  static const Color emergencyRed = Color(0xFFD00B0B);
  static const Color emergencyDarkText = Color(0xFF7A0406);
  static const Color emergencySoft = Color(0xFFFDECEC);
  static const Color emergencyBorder = Color(0xFFF5B8B8);
  static const Color sosPulseOuter = Color(0xFFF9C6C6);
  static const Color sosPulseMid = Color(0xFFF29A9A);

  static const Color warningAmber = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFCD34D);

  static const Color safeGreen = Color(0xFF15803D);
  static const Color safeDotGreen = Color(0xFF0ED00B); // Exact Figma smartwatch dot
  static const Color safeSoft = Color(0xFFECFDF5);
  static const Color safeBorder = Color(0xFF86EFAC);

  // Neutral Surfaces & Typography (Figma CONCEPTING)
  static const Color bgCanvas = Color(0xFFFFFFFF);
  static const Color bgSurface = Color(0xFFFFFFFF);
  static const Color neutralCard = Color(0xFFF0F0F0);
  static const Color neutralInput = Color(0xFFD9D9D9);
  static const Color neutralPill = Color(0xFFE5E5E5);
  static const Color darkSurface = Color(0xFF0F172A);
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF334155);
  static const Color textMuted = Color(0xFF737373);
  static const Color borderDefault = Color(0xFFE5E7EB);
  static const Color borderStrong = Color(0xFFD1D5DB);

  /// Horizontal Figma NavBar / Divider / Text Gradient (Crimson -> Plum -> Teal)
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[
      brandCrimson,
      brandMidPlum,
      brandMidIndigo,
      brandPrimary,
    ],
    stops: <double>[0.0, 0.36, 0.70, 1.0],
  );

  /// Full-Screen Diagonal Gradient (Splash, Login, Register, Emergency Call)
  static const LinearGradient figmaBackdropGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      brandCrimson,
      Color(0xFF7E0B38),
      Color(0xFF53235F),
      brandPrimary,
    ],
    stops: <double>[0.0, 0.35, 0.72, 1.0],
  );
}

class MedifirstRadius {
  MedifirstRadius._();

  static const double card = 16;
  static const double control = 14;
  static const double pill = 999;
}

class MedifirstSpacing {
  MedifirstSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
}
