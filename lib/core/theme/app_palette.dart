import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Har mode (light / dark / amoled) ke surface, border aur text ke rang.
/// Screens mein hamesha `context.palette` use karo.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.sheet,
    required this.sheetSolid,
    required this.nav,
    required this.glassFill,
    required this.glassFillStrong,
    required this.glassBorder,
    required this.glassBorderStrong,
    required this.textPrimary,
    required this.textMuted,
    required this.textFaint,
    required this.accent,
    required this.divider,
    required this.toggleOff,
    required this.dotInactive,
    required this.glow,
    required this.glowBottom,
  });

  final bool isDark;
  final Color bg;
  final Color surface;
  final Color sheet; // translucent vault/unlock card
  final Color sheetSolid; // bottom sheets / dialogs
  final Color nav;
  final Color glassFill;
  final Color glassFillStrong;
  final Color glassBorder;
  final Color glassBorderStrong;
  final Color textPrimary;
  final Color textMuted;
  final Color textFaint;
  final Color accent; // cyan jaisa, light mein gehra taake nazar aaye
  final Color divider;
  final Color toggleOff;
  final Color dotInactive;
  final Color glow; // top-right violet halo
  final Color glowBottom; // bottom-left teal halo

  // ───────── DARK ─────────
  static const dark = AppPalette(
    isDark: true,
    bg: Color(0xFF0B0E1A),
    surface: Color(0xFF12162B),
    sheet: Color(0xE60E1224),
    sheetSolid: Color(0xFF16141F),
    nav: Color(0xD914182C),
    glassFill: Color(0x0FFFFFFF),
    glassFillStrong: Color(0x14FFFFFF),
    glassBorder: Color(0x1CFFFFFF),
    glassBorderStrong: Color(0x24FFFFFF),
    textPrimary: Colors.white,
    textMuted: Color(0xFF8E93B3),
    textFaint: Color(0xFF6B7094),
    accent: AppColors.cyan,
    divider: Color(0x1AFFFFFF),
    toggleOff: Color(0xFF343A58),
    dotInactive: Color(0xFF3A4062),
    glow: AppColors.violetGlow,
    glowBottom: Color(0x3322E4FF), // cyan 20%
  );

  // ───────── AMOLED (pure black) ─────────
  static const amoled = AppPalette(
    isDark: true,
    bg: Colors.black,
    surface: Colors.black,
    sheet: Color(0xF2080808),
    sheetSolid: Color(0xFF0A0A0A),
    nav: Color(0xF2000000),
    glassFill: Color(0x0DFFFFFF),
    glassFillStrong: Color(0x14FFFFFF),
    glassBorder: Color(0x26FFFFFF), // black par outline thodi zyada chahiye
    glassBorderStrong: Color(0x33FFFFFF),
    textPrimary: Colors.white,
    textMuted: Color(0xFF8E93B3),
    textFaint: Color(0xFF6B7094),
    accent: AppColors.cyan,
    divider: Color(0x1FFFFFFF),
    toggleOff: Color(0xFF2A2E45),
    dotInactive: Color(0xFF30354F),
    glow: Color(0x407C5CFF),
    glowBottom: Color(0x2622E4FF), // cyan 15% (black par thoda halka)
  );

  // ───────── LIGHT ─────────
  static const light = AppPalette(
    isDark: false,
    bg: Color(0xFFECEEF2),
    surface: Colors.white,
    sheet: Color(0xF2FFFFFF),
    sheetSolid: Colors.white,
    nav: Color(0xE6FFFFFF),
    glassFill: Color(0xE6FFFFFF),
    glassFillStrong: Colors.white,
    glassBorder: Color(0x1A0F121D),
    glassBorderStrong: Color(0x2E0F121D),
    textPrimary: Color(0xFF0F121D),
    textMuted: Color(0xFF5A607A),
    textFaint: Color(0xFF8A90A8),
    accent: Color(0xFF0891B2),
    divider: Color(0x1A0F121D),
    toggleOff: Color(0xFFC9CEDC),
    dotInactive: Color(0xFFC4C9D8),
    glow: Color(0x337C5CFF),
    glowBottom: Color(0x2622E4FF),
  );

  /// Light mode mein rangeen icon/text ko gehra kar deta hai taake
  /// safed card par saaf dikhe. Dark/amoled mein rang wahi rehta hai.
  Color readable(Color c) {
    if (isDark) return c;
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness * 0.62).clamp(0.0, 1.0)).toColor();
  }

  @override
  AppPalette copyWith() => this; // immutable, koi field override nahi hoti

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      sheet: l(sheet, other.sheet),
      sheetSolid: l(sheetSolid, other.sheetSolid),
      nav: l(nav, other.nav),
      glassFill: l(glassFill, other.glassFill),
      glassFillStrong: l(glassFillStrong, other.glassFillStrong),
      glassBorder: l(glassBorder, other.glassBorder),
      glassBorderStrong: l(glassBorderStrong, other.glassBorderStrong),
      textPrimary: l(textPrimary, other.textPrimary),
      textMuted: l(textMuted, other.textMuted),
      textFaint: l(textFaint, other.textFaint),
      accent: l(accent, other.accent),
      divider: l(divider, other.divider),
      toggleOff: l(toggleOff, other.toggleOff),
      dotInactive: l(dotInactive, other.dotInactive),
      glow: l(glow, other.glow),
      glowBottom: l(glowBottom, other.glowBottom),
    );
  }
}

extension AppPaletteX on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.dark;
}