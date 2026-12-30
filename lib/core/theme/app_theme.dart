import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const ink = Color(0xFF211F39);
  static const muted = Color(0xFF68697F);
  static const violet = Color(0xFF6246D9);
  static const lavender = Color(0xFFEFECFF);
  static const mint = Color(0xFF88E7CA);
  static const line = Color(0xFFE7E6F0);
}

abstract final class AppTheme {
  static const numbers = [FontFeature.tabularFigures()];
  static const heading = TextStyle(
    fontSize: 23,
    fontWeight: FontWeight.w700,
    letterSpacing: -.6,
  );

  static ThemeData light() {
    final colors = ColorScheme.fromSeed(seedColor: AppColors.violet).copyWith(
      primary: AppColors.violet,
      surface: Colors.white,
      onSurface: AppColors.ink,
      outlineVariant: AppColors.line,
      onSurfaceVariant: AppColors.muted,
    );
    return ThemeData(
      colorScheme: colors,
      visualDensity: VisualDensity.standard,
      scaffoldBackgroundColor: const Color(0xFFF7F7FC),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
