import 'package:flutter/material.dart';

class CutFlowColors {
  static const Color bgCanvas = Color(0xFF07090E);
  static const Color bgPanel = Color(0xFF10131C);
  static const Color bgCard = Color(0xFF171C28);
  static const Color bgElevated = Color(0xFF1F2636);
  static const Color border = Color(0xFF252E42);
  static const Color borderHighlight = Color(0xFF33415C);

  static const Color accent = Color(0xFF22D3EE); // Electric cyan
  static const Color accentPrimary = Color(0xFF3B82F6); // Studio blue
  static const Color accentViolet = Color(0xFF8B5CF6); // Neon violet
  static const Color danger = Color(0xFFF43F5E);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // Track colors
  static const Color trackVideo = Color(0xFF3B82F6);
  static const Color trackImage = Color(0xFF8B5CF6);
  static const Color trackText = Color(0xFFEC4899);
  static const Color trackAudio = Color(0xFF10B981);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3B82F6), Color(0xFF06B6D4)],
  );

  static const LinearGradient proAccentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6366F1), Color(0xFF22D3EE)],
  );
}

class CutFlowBreakpoints {
  static const double desktop = 900.0;

  static bool isDesktop(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= desktop;
  }
}

/// Floating rounded dark-studio panel container used across the workspace.
class StudioPanel extends StatelessWidget {
  const StudioPanel({
    super.key,
    required this.child,
    this.padding,
    this.radius = 14,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: CutFlowColors.bgPanel,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: CutFlowColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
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
      backgroundColor: CutFlowColors.bgCanvas,
      foregroundColor: CutFlowColors.textPrimary,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: CutFlowColors.bgCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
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
      overlayColor: CutFlowColors.accent.withValues(alpha: 0.18),
      trackHeight: 3,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.5),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: CutFlowColors.bgCard,
      selectedColor: CutFlowColors.accentPrimary.withValues(alpha: 0.25),
      side: const BorderSide(color: CutFlowColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      labelStyle: const TextStyle(fontSize: 11.5, color: CutFlowColors.textPrimary),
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
    snackBarTheme: SnackBarThemeData(
      backgroundColor: CutFlowColors.bgElevated,
      contentTextStyle: const TextStyle(color: CutFlowColors.textPrimary),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: CutFlowColors.borderHighlight),
      ),
    ),
  );
}
