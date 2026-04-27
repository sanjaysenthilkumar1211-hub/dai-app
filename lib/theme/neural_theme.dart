import 'dart:ui';
import 'package:flutter/material.dart';

/// Neural Intelligence OS theme — futuristic color palette, gradients,
/// glassmorphism helpers, and risk-driven color mapping.
class NeuralTheme {
  NeuralTheme._();

  // ── Background Gradient Stops ─────────────────────────────────
  static const Color bgTop    = Color(0xFF0B0F2A);
  static const Color bgMid    = Color(0xFF11163A);
  static const Color bgBottom = Color(0xFF0B0F2A);

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [bgTop, bgMid, bgBottom],
  );

  // ── Primary Accent Colors ─────────────────────────────────────
  static const Color cyan   = Color(0xFF00F5FF);
  static const Color purple = Color(0xFF6C5CE7);
  static const Color green  = Color(0xFF00FFAE);
  static const Color red    = Color(0xFFFF3D71);

  // ── Neutral / Surface ─────────────────────────────────────────
  static const Color surface     = Color(0xFF151A3A);
  static const Color cardBg      = Color(0x1AFFFFFF); // 10 % white
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textMuted   = Color(0xFFB0B0C0);

  // ── Risk‑based Color Mapping ──────────────────────────────────

  /// Returns a colour for the given [riskLevel] string
  /// ("healthy", "moderate", "high").
  static Color riskColor(String riskLevel) {
    switch (riskLevel.toLowerCase()) {
      case 'high':
        return red;
      case 'moderate':
        return purple;
      default:
        return cyan;
    }
  }

  /// Returns a colour by numeric score thresholds.
  static Color riskColorFromScore(double score) {
    if (score >= 65) return red;
    if (score >= 35) return purple;
    return cyan;
  }

  // ── Glassmorphism Card Decoration ─────────────────────────────

  /// Standard glass card decoration: blurred backdrop + 10 % white fill.
  static BoxDecoration glassCardDecoration({
    double borderRadius = 20,
    double opacity = 0.10,
  }) {
    return BoxDecoration(
      color: Colors.white.withValues(alpha: opacity),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: Colors.white.withValues(alpha: 0.08),
        width: 1,
      ),
    );
  }

  /// Wrap a child with a glassmorphism container.
  static Widget glassCard({
    required Widget child,
    double borderRadius = 20,
    double blurSigma = 18,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          decoration: glassCardDecoration(borderRadius: borderRadius),
          padding: padding,
          child: child,
        ),
      ),
    );
  }

  // ── ThemeData (dark‑only – neural mode) ───────────────────────

  static ThemeData get themeData => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgTop,
        primaryColor: cyan,
        colorScheme: const ColorScheme.dark(
          primary: cyan,
          secondary: purple,
          surface: surface,
          error: red,
        ),
        cardTheme: CardThemeData(
          color: cardBg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            color: textPrimary,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
          headlineSmall: TextStyle(
            color: textPrimary,
            fontWeight: FontWeight.w600,
          ),
          bodyLarge: TextStyle(color: textPrimary),
          bodyMedium: TextStyle(color: textMuted),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: surface,
          indicatorColor: cyan.withValues(alpha: 0.15),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(color: textMuted, fontSize: 11),
          ),
        ),
      );
}
