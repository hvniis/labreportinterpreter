import 'package:flutter/material.dart';

/// Modern look: soft indigo + sky blue (agreed palette). Red / amber / green are used ONLY for result status,
/// always together with an icon and a label (never colour alone). Raleway font.
class AppColors {
  static const primary = Color(0xFF3A4BB8);       // indigo: headers, main buttons
  static const primaryDark = Color(0xFF2A3892);
  static const primarySoft = Color(0xFFE9ECFB);
  static const background = Color(0xFFF4F6FD);
  static const ink = Color(0xFF1E2757);
  static const muted = Color(0xFF6B739C);
  static const outline = Color(0xFFE3E7F5);
  static const dark = Color(0xFF2A3892);

  // Food accent. White text on #4DA3FF is low contrast, so text and icons use skyDeep.
  static const sky = Color(0xFF4DA3FF);           // decorations only
  static const skyDeep = Color(0xFF1F73D1);       // banner fill, food icons, text on sky
  static const skySoft = Color(0xFFE1EFFF);

  static const redBorder = Color(0xFFD93B4A);
  static const redFill = Color(0xFFFDECEE);
  static const redText = Color(0xFFB3261E);

  static const amberBorder = Color(0xFFD98A00);
  static const amberFill = Color(0xFFFFF3DB);
  static const amberText = Color(0xFF8F5300);

  static const greenBorder = Color(0xFF2E9E6B);
  static const greenFill = Color(0xFFE4F5EC);
  static const greenText = Color(0xFF1F7A50);

  static const neutralBorder = Color(0xFFC9CFE8);
  static const neutralFill = Color(0xFFF1F3FA);
}

class LevelStyle {
  final Color border;
  final Color fill;
  final Color text;
  final IconData icon;
  const LevelStyle(this.border, this.fill, this.text, this.icon);
}

/// level is the backend's: attention | watch | normal | info | unknown
LevelStyle styleFor(String level) {
  switch (level) {
    case 'attention':
      return const LevelStyle(AppColors.redBorder, AppColors.redFill, AppColors.redText, Icons.error_outline_rounded);
    case 'watch':
      return const LevelStyle(AppColors.amberBorder, AppColors.amberFill, AppColors.amberText, Icons.visibility_outlined);
    case 'normal':
      return const LevelStyle(AppColors.greenBorder, AppColors.greenFill, AppColors.greenText, Icons.check_circle_outline_rounded);
    default:
      return const LevelStyle(AppColors.neutralBorder, AppColors.neutralFill, AppColors.muted, Icons.info_outline_rounded);
  }
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary, primary: AppColors.primary, surface: Colors.white);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: AppColors.background, fontFamily: 'Raleway');
  return base.copyWith(
    // Raleway is bundled in assets/fonts (all weights), so every FontWeight in the app renders as designed.
    textTheme: base.textTheme.apply(fontFamily: 'Raleway', bodyColor: AppColors.ink, displayColor: AppColors.ink),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.outline, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
  );
}
