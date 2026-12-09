import 'package:flutter/material.dart';

class CutFlowColors {
  static const Color bgCanvas = Color(0xFF0B0D12);
  static const Color bgPanel = Color(0xFF131722);
  static const Color bgCard = Color(0xFF1B2130);
  static const Color bgElevated = Color(0xFF232B3E);
  static const Color border = Color(0xFF2A3348);

  static const Color accent = Color(0xFF22D3EE); // Cyan studio accent
  static const Color accentPrimary = Color(0xFF3B82F6); // Electric blue
  static const Color danger = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // Track colors
  static const Color trackVideo = Color(0xFF2563EB);
  static const Color trackImage = Color(0xFF8B5CF6);
  static const Color trackText = Color(0xFFEC4899);
  static const Color trackAudio = Color(0xFF10B981);
}

class CutFlowBreakpoints {
  static const double desktop = 900.0;

  static bool isDesktop(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= desktop;
  }
}

ThemeData buildCutFlowTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: CutFlowColors.bgCanvas,
    splashFactory: InkRipple.splashFactory,
    colorScheme: const ColorScheme.dark(
      primary: CutFlowColors.accentPrimary,
      secondary: CutFlowColors.accent,
      surface: CutFlowColors.bgPanel,
      error: CutFlowColors.danger,
      onPrimary: Colors.white,
      onSecondary: Color(0xFF041016),
      onSurface: CutFlowColors.textPrimary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: CutFlowColors.bgPanel,
      foregroundColor: CutFlowColors.textPrimary,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: CutFlowColors.bgCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: CutFlowColors.border),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: CutFlowColors.border,
      thickness: 1,
      space: 1,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: CutFlowColors.accent,
      inactiveTrackColor: CutFlowColors.bgElevated,
      thumbColor: Colors.white,
      overlayColor: CutFlowColors.accent.withValues(alpha: 0.2),
      trackHeight: 3,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CutFlowColors.bgCanvas,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: CutFlowColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: CutFlowColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: CutFlowColors.accent, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: CutFlowColors.bgElevated,
      contentTextStyle: TextStyle(color: CutFlowColors.textPrimary),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
