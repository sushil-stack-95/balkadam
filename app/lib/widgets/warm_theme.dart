import 'package:flutter/material.dart';

class WarmPalette {
  static const Color saffron = Color(0xFFF28C28);
  static const Color turmeric = Color(0xFFFFC857);
  static const Color cream = Color(0xFFFFF8EC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color lotusPink = Color(0xFFF48FB1);
  static const Color peacockTeal = Color(0xFF2A9D8F);
  static const Color sky = Color(0xFF4EA8DE);
  static const Color ink = Color(0xFF2B2A29);
  static const Color mutedInk = Color(0xFF6B655D);
  static const Color safeGreen = Color(0xFF2E7D32);

  static ThemeData buildTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: saffron,
        primary: saffron,
        secondary: peacockTeal,
        surface: cream,
      ),
      scaffoldBackgroundColor: cream,
      appBarTheme: const AppBarTheme(
        backgroundColor: cream,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 1.5,
        shadowColor: Colors.black12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(56, 56), // Accessibility rule: min 56x56 dp
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          backgroundColor: saffron,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
