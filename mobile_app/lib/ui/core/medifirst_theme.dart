import 'package:flutter/material.dart';
import 'medifirst_tokens.dart';

ThemeData buildMedifirstTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: MedifirstColors.brandPrimary,
    primary: MedifirstColors.brandPrimary,
    onPrimary: Colors.white,
    secondary: MedifirstColors.safeGreen,
    onSecondary: Colors.white,
    error: MedifirstColors.emergencyRed,
    onError: Colors.white,
    surface: MedifirstColors.bgSurface,
    onSurface: MedifirstColors.textPrimary,
    brightness: Brightness.light,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: MedifirstColors.bgCanvas,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: MedifirstColors.bgSurface,
      foregroundColor: MedifirstColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: MedifirstColors.textPrimary,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: MedifirstColors.bgSurface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MedifirstRadius.card),
        side: const BorderSide(color: MedifirstColors.borderDefault),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MedifirstColors.bgSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: MedifirstColors.borderStrong, width: 1.4),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: MedifirstColors.borderStrong, width: 1.4),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: MedifirstColors.brandPrimary, width: 1.8),
      ),
      labelStyle: const TextStyle(fontSize: 12.5, color: MedifirstColors.textMuted),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: MedifirstColors.brandPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MedifirstRadius.control),
        ),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MedifirstColors.textPrimary,
        backgroundColor: MedifirstColors.bgSurface,
        side: const BorderSide(color: MedifirstColors.borderStrong, width: 1.4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MedifirstRadius.control),
        ),
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: MedifirstColors.bgSurface,
      indicatorColor: MedifirstColors.brandSoft,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          color: selected ? MedifirstColors.brandPrimary : MedifirstColors.textMuted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? MedifirstColors.brandPrimary : MedifirstColors.textMuted,
          size: 22,
        );
      }),
    ),
  );
}
