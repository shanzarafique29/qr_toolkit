import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import 'app_palette.dart';

class AppTheme {
  static ThemeData get dark => _build(
        base: ThemeData.dark(useMaterial3: true),
        palette: AppPalette.dark,
        scheme: ColorScheme.dark(
          primary: AppColors.violet,
          secondary: AppColors.cyan,
          surface: AppColors.surfaceDark,
          onSurface: AppPalette.dark.textPrimary,
          error: AppColors.coral,
        ),
      );

  static ThemeData get amoled => _build(
        base: ThemeData.dark(useMaterial3: true),
        palette: AppPalette.amoled,
        scheme: ColorScheme.dark(
          primary: AppColors.violet,
          secondary: AppColors.cyan,
          surface: Colors.black,
          onSurface: AppPalette.amoled.textPrimary,
          error: AppColors.coral,
        ),
      );

  static ThemeData get light => _build(
        base: ThemeData.light(useMaterial3: true),
        palette: AppPalette.light,
        scheme: ColorScheme.light(
          primary: AppColors.violet,
          secondary: AppColors.cyan,
          surface: Colors.white,
          surfaceContainerHigh: const Color(0xFFE2E5EC), // pehle 7 digits thay
          onSurface: AppPalette.light.textPrimary,
          error: AppColors.coral,
        ),
      );

  static ThemeData _build({
    required ThemeData base,
    required AppPalette palette,
    required ColorScheme scheme,
  }) {
    final body = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: palette.textPrimary,
      displayColor: palette.textPrimary,
    );

    return base.copyWith(
      scaffoldBackgroundColor: palette.bg,
      colorScheme: scheme,
      cardColor: palette.surface,
      dividerColor: palette.divider,
      dividerTheme: DividerThemeData(color: palette.divider),
      iconTheme: IconThemeData(color: palette.textPrimary),
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: palette.textPrimary,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.sheetSolid,
        modalBackgroundColor: palette.sheetSolid,
        surfaceTintColor: Colors.transparent,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.violet
              : palette.toggleOff,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 50),
          foregroundColor: palette.textPrimary,
          side: BorderSide(color: palette.glassBorderStrong),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      textTheme: body.copyWith(
        headlineMedium: GoogleFonts.spaceGrotesk(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: palette.textPrimary,
        ),
        titleLarge: GoogleFonts.spaceGrotesk(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: palette.textPrimary,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          color: palette.textPrimary,
        ),
        bodySmall: GoogleFonts.inter(
          fontSize: 12,
          color: palette.textMuted,
        ),
      ),
    );
  }

  /// Rang jaan boojh kar nahi diya: ye Text ke andar theme ka text color lega.
  static TextStyle get mono => GoogleFonts.jetBrainsMono(fontSize: 12);
}