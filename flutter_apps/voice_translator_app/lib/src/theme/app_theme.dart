import 'package:flutter/material.dart';

/// Comprehensive Cosmic Galaxy & Signal Light Design System Tokens
/// Adhering to WCAG AA accessibility, Material 3, and UI/UX Pro Max standards.
class AppTheme {
  // Cosmic Dark Colors (Galaxy & Rooms)
  static const Color cosmicBackground = Color(0xFF09071A);
  static const Color cosmicCardBg = Color(0xFF14112E);
  static const Color cosmicCardBorder = Color(0xFF2B2556);
  static const Color cosmicSurfaceElevated = Color(0xFF1B163B);
  static const Color cosmicSurfaceHigher = Color(0xFF231D4D);
  static const Color cosmicSurfaceBorder = Color(0xFF352E6A);
  static const Color cosmicAccentPurple = Color(0xFF7F32FF);
  static const Color cosmicAccentPink = Color(0xFFD946EF);
  static const Color cosmicGlowCyan = Color(0xFF06B6D4);
  static const Color cosmicAccentCyan = Color(0xFF06B6D4);

  // Status & Accent Tokens (WCAG AA compliant contrast)
  static const Color cosmicGold = Color(0xFFFBBF24);
  static const Color cosmicAmber = Color(0xFFF59E0B);
  static const Color cosmicEmerald = Color(0xFF10B981);
  static const Color cosmicRose = Color(0xFFF43F5E);
  static const Color cosmicIndigo = Color(0xFF6366F1);
  static const Color cosmicBlue = Color(0xFF38BDF8);

  // Signal Light Colors (Chats & Light Theme)
  static const Color signalBackground = Color(0xFFF7F8FD);
  static const Color signalCardBg = Colors.white;
  static const Color signalTextPrimary = Color(0xFF1E1B4B);
  static const Color signalTextSecondary = Color(0xFF64748B);
  static const Color signalBubbleUser = Color(0xFF6366F1);
  static const Color signalBubbleOther = Color(0xFFF1F5F9);

  // Typography Contrast Tokens
  static const Color textPrimaryDark = Color(0xFFF8FAFC);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color textMutedDark = Color(0xFF64748B);

  // Universal Accents
  static const Color onlineGreen = Color(0xFF10B981);
  static const Color liveRed = Color(0xFFEF4444);

  // Linear & Radial Gradients
  static const RadialGradient cosmicOrbitalGlow = RadialGradient(
    colors: [
      Color(0x997F32FF),
      Color(0x333B0764),
      Color(0x0009071A),
    ],
    radius: 0.85,
  );

  static const LinearGradient purpleGradient = LinearGradient(
    colors: [Color(0xFF7F32FF), Color(0xFFA855F7)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient neonButtonGradient = LinearGradient(
    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
  );

  static const LinearGradient cyanGlowGradient = LinearGradient(
    colors: [Color(0xFF06B6D4), Color(0xFF3B82F6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cosmicCardGlassGradient = LinearGradient(
    colors: [
      Color(0xFF1B163B),
      Color(0xFF14112E),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFFBBF24)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Animation Timers
  static const Duration fastAnim = Duration(milliseconds: 150);
  static const Duration normalAnim = Duration(milliseconds: 250);
  static const Duration smoothAnim = Duration(milliseconds: 350);

  // Dynamic Theme Helpers
  static bool isDark(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  static Color scaffoldBg(BuildContext context) {
    return isDark(context) ? cosmicBackground : signalBackground;
  }

  static Color cardBg(BuildContext context) {
    return isDark(context) ? cosmicCardBg : signalCardBg;
  }

  static Color surfaceElevated(BuildContext context) {
    return isDark(context) ? cosmicSurfaceElevated : Colors.white;
  }

  static Color cardBorderColor(BuildContext context) {
    return isDark(context) ? cosmicCardBorder : const Color(0xFFE2E8F0);
  }

  static Color textPrimary(BuildContext context) {
    return isDark(context) ? textPrimaryDark : signalTextPrimary;
  }

  static Color textSecondary(BuildContext context) {
    return isDark(context) ? textSecondaryDark : signalTextSecondary;
  }

  static Color textMuted(BuildContext context) {
    return isDark(context) ? textMutedDark : const Color(0xFF94A3B8);
  }

  // Pre-configured Glassmorphism & Card Decorations
  static BoxDecoration cosmicCardDecoration({
    double radius = 18,
    Color? borderColor,
    bool elevated = false,
  }) {
    return BoxDecoration(
      color: elevated ? cosmicSurfaceElevated : cosmicCardBg,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? cosmicCardBorder,
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.25),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  static BoxDecoration cosmicGlowCardDecoration({
    double radius = 18,
    Color glowColor = cosmicAccentPurple,
  }) {
    return BoxDecoration(
      color: cosmicCardBg,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: glowColor.withValues(alpha: 0.35),
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: glowColor.withValues(alpha: 0.18),
          blurRadius: 16,
          spreadRadius: 1,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  static BoxDecoration neonPillDecoration({
    LinearGradient gradient = neonButtonGradient,
    double radius = 999,
  }) {
    return BoxDecoration(
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF6366F1).withValues(alpha: 0.35),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: cosmicBackground,
      colorScheme: const ColorScheme.dark(
        primary: cosmicAccentPurple,
        secondary: cosmicAccentPink,
        surface: cosmicCardBg,
        onSurface: Colors.white,
      ),
      useMaterial3: true,
      cardTheme: CardThemeData(
        color: cosmicCardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: cosmicCardBorder, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: signalBackground,
      colorScheme: const ColorScheme.light(
        primary: signalBubbleUser,
        secondary: cosmicAccentPurple,
        surface: signalCardBg,
        onSurface: signalTextPrimary,
      ),
      useMaterial3: true,
      cardTheme: CardThemeData(
        color: signalCardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
    );
  }
}

/// Spacing System adhering to 8-point spatial grid
class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
  static const double quad = 48.0;
}

/// Border Radius hierarchy for professional visual consistency
class AppRadius {
  static const double xs = 6.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double pill = 999.0;
}
