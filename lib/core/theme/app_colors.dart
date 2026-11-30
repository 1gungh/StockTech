import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Main backgrounds (StockTech design tokens)
  static const Color background = Color(0xFF0B1020);
  static const Color surface = Color(0xFF121D30); // Primary Card
  static const Color surfaceSecondary = Color(0xFF192840); // Secondary Card
  static const Color surfaceElevated = Color(0xFF1B2747);

  // Brand colors
  static const Color primary = Color(0xFF7967FF);
  static const Color primaryDark = Color(0xFF5948DF);
  static const Color primaryLight = Color(0xFF9A8BFF);
  static const Color accentBlue = Color(0xFF6B91FF); // Primary Blue
  static const Color aiViolet = Color(0xFFAD91FF); // AI Violet

  // Chart overlay colors (Trading Plan)
  static const Color chartEntry = Color(0xFF6B91FF);
  static const Color chartSupport = Color(0xFF20C997);
  static const Color chartResistance = Color(0xFFF07882);
  static const Color chartStopLoss = Color(0xFFFF3F62);
  static const Color chartTarget = Color(0xFFFFB020);

  // Borders
  static const Color border = Color(0xFF25345A);
  static const Color borderHighlight = Color(0xFF5948DF);

  // Text colors
  static const Color textPrimary = Color(0xFFEDF1FF);
  static const Color textSecondary = Color(0xFF9AA8C5);
  static const Color textMuted = Color(0xFF8492B0);

  // Financial indicators
  static const Color positive = Color(0xFF20C997);
  static const Color negative = Color(0xFFF07882);
  static const Color warning = Color(0xFFFFB020);

  // Financial indicator backgrounds
  static const Color positiveBackground = Color(0xFF103A2B);
  static const Color negativeBackground = Color(0xFF3A1928);
  static const Color warningBackground = Color(0xFF3A2D13);

  // Utility colors
  static const Color inputBackground = Color(0xFF0C1627);
  static const Color transparent = Colors.transparent;
  static const Color white = Colors.white;
}
