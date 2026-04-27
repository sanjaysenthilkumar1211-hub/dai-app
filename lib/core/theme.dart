import 'package:flutter/material.dart';

/// Unified theme system for DAI 2.0 – dark & light modes.
class DAITheme {
  DAITheme._();

  // ── Dark Palette ──────────────────────────────────────────────
  static const Color primary = Color(0xFF6C63FF);
  static const Color secondary = Color(0xFF00D9FF);
  static const Color danger = Color(0xFFFF4757);
  static const Color warning = Color(0xFFFFBE21);
  static const Color success = Color(0xFF2ED573);
  static const Color surface = Color(0xFF1E1E2E);
  static const Color background = Color(0xFF0F0F1A);
  static const Color cardColor = Color(0xFF252540);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB0B0C0);

  // ── Light Palette ─────────────────────────────────────────────
  static const Color lightSurface = Color(0xFFF5F5FA);
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightCardColor = Color(0xFFEEEEF5);
  static const Color lightTextPrimary = Color(0xFF1A1A2E);
  static const Color lightTextSecondary = Color(0xFF6B6B80);

  // ── Dark ThemeData ────────────────────────────────────────────
  static ThemeData get darkTheme => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        primaryColor: primary,
        colorScheme: const ColorScheme.dark(
          primary: primary,
          secondary: secondary,
          surface: surface,
          error: danger,
        ),
        cardTheme: CardThemeData(
          color: cardColor,
          elevation: 4,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        textTheme: const TextTheme(
          headlineLarge:
              TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
          bodyLarge: TextStyle(color: textPrimary),
          bodyMedium: TextStyle(color: textSecondary),
        ),
      );

  // ── Light ThemeData ───────────────────────────────────────────
  static ThemeData get lightTheme => ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: lightBackground,
        primaryColor: primary,
        colorScheme: const ColorScheme.light(
          primary: primary,
          secondary: secondary,
          surface: lightSurface,
          error: danger,
        ),
        cardTheme: CardThemeData(
          color: lightCardColor,
          elevation: 2,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: lightTextPrimary),
          titleTextStyle: TextStyle(
            color: lightTextPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        textTheme: const TextTheme(
          headlineLarge:
              TextStyle(color: lightTextPrimary, fontWeight: FontWeight.bold),
          bodyLarge: TextStyle(color: lightTextPrimary),
          bodyMedium: TextStyle(color: lightTextSecondary),
        ),
      );

  /// Returns a colour representing the risk band for [score].
  static Color riskColor(double score) {
    if (score >= 65) return danger;
    if (score >= 35) return warning;
    return success;
  }
}
