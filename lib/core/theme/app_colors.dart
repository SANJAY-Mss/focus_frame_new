import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Backgrounds
  static const Color background = Color(0xFF080B14);
  static const Color surface = Color(0xFF0F1421);
  static const Color surface2 = Color(0xFF161C2E);
  static const Color surface3 = Color(0xFF1E2540);

  // Brand
  static const Color primary = Color(0xFF6C63FF);
  static const Color primaryLight = Color(0xFF9D97FF);
  static const Color primaryDark = Color(0xFF4A42D4);

  // Accents
  static const Color cyan = Color(0xFF00E5FF);
  static const Color emerald = Color(0xFF00D9A6);
  static const Color amber = Color(0xFFFFB830);
  static const Color warning = Color(0xFFFF6B35);
  static const Color error = Color(0xFFFF4560);

  // Text
  static const Color textPrimary = Color(0xFFEEF0FF);
  static const Color textSecondary = Color(0xFF8B92B8);
  static const Color textHint = Color(0xFF4A5068);

  // Borders & Dividers
  static const Color border = Color(0xFF1E2540);
  static const Color divider = Color(0xFF232A42);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF00E5FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient dangerGradient = LinearGradient(
    colors: [Color(0xFFFF4560), Color(0xFFFF6B35)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF00D9A6), Color(0xFF00E5FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient surfaceGradient = LinearGradient(
    colors: [Color(0xFF0F1421), Color(0xFF161C2E)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Glows
  static Color primaryGlow = const Color(0xFF6C63FF).withOpacity(0.3);
  static Color cyanGlow = const Color(0xFF00E5FF).withOpacity(0.25);
  static Color errorGlow = const Color(0xFFFF4560).withOpacity(0.3);
}
