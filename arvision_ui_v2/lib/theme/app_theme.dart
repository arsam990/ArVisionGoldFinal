
import 'package:flutter/material.dart';

class ARVisionTheme {
  // === BACKGROUND ===
  static const Color bgTop = Color(0xFF03040A);
  static const Color bgBottom = Color(0xFF050A14);

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [bgTop, bgBottom],
  );

  // === INK (Text) ===
  static const Color inkPrimary = Color(0xFFEAF2FF);
  static const Color inkMuted = Color(0xFF9AA8C4);

  // === NEONS ===
  static const Color neonCyan = Color(0xFF35E6FF);
  static const Color neonViolet = Color(0xFFB06CFF);
  static const Color neonGold = Color(0xFFF3C35D);
  static const Color neonLime = Color(0xFF43FFB0);   // BUY
  static const Color neonRed = Color(0xFFFF5A7A);    // SELL
  static const Color neonAmber = Color(0xFFFFCC66);  // WAIT

  // === GLASS SHELL ===
  static const LinearGradient glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.fromRGBO(12, 18, 34, 0.60),
      Color.fromRGBO(10, 14, 28, 0.38),
    ],
  );
  static const Color glassBorder = Color.fromRGBO(255, 255, 255, 0.10);
  static const Color glassInnerHighlight = Color.fromRGBO(255, 255, 255, 0.04);

  // === SHADOWS ===
  static const BoxShadow dropShadow = BoxShadow(
    color: Color.fromRGBO(0, 0, 0, 0.55),
    blurRadius: 60,
    offset: Offset(0, 24),
  );

  // === BUTTON GRADIENT (135deg Cyan -> Violet -> Gold) ===
  static const LinearGradient primaryButtonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [neonCyan, neonViolet, neonGold],
    stops: [0.0, 0.55, 1.0],
  );

  // === GLOBAL THEME DATA ===
  static ThemeData get themeData => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgBottom,
        fontFamily: 'Inter',
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: inkPrimary, letterSpacing: 0.2),
          bodyMedium: TextStyle(color: inkPrimary, letterSpacing: 0.2),
          bodySmall: TextStyle(color: inkMuted, letterSpacing: 0.3),
          titleLarge: TextStyle(
              color: inkPrimary, fontWeight: FontWeight.w700, letterSpacing: 0.5),
        ),
        colorScheme: const ColorScheme.dark(
          primary: neonCyan,
          secondary: neonViolet,
          tertiary: neonGold,
          surface: Color(0xFF0C1222),
        ),
      );
}