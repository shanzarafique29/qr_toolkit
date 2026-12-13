import 'package:flutter/material.dart';

abstract class AppColors {
  // ───────── Brand / Accent ─────────
  static const violet = Color(0xFF7C5CFF); // primary
  static const cyan = Color(0xFF22E4FF); // secondary
  static const mint = Color(0xFF3DFFB0); // success / safe
  static const coral = Color(0xFFFF5C7A); // danger / risky
  static const amber = Color(0xFFFFB84D); // warning / favorite
  static const orange = Color(0xFFFF8C3C); // extra (grade D)

  // Semantic names (code mein yahi use karo)
  static const success = mint;
  static const warning = amber;
  static const danger = coral;
  static const info = cyan;

  // ───────── Backgrounds / Surfaces ─────────
  static const bg = Color(0xFF0B0E1A); // app background
  static const surfaceDark = Color(0xFF12162B); // ring/donut ke andar
  static const nav = Color(0xD914182C); // bottom nav (85%)
  static const sheet = Color(0xE60E1224); // vault/unlock card (90%)
  static const scrim = Color(0x80000000); // camera overlay dim

  // ───────── Camera ─────────
  static const cameraBase = Color(0xFF0A0F1C);
  static const cameraGlow1 = Color(0xFF26405A);
  static const cameraGlow2 = Color(0xFF3B2A63);

  // ───────── Glass ─────────
  static const glassFill = Color(0x0FFFFFFF); // 6% white
  static const glassFillStrong = Color(0x14FFFFFF); // 8% (outlined button)
  static const glassBorder = Color(0x1CFFFFFF); // 11% white
  static const glassBorderStrong = Color(0x24FFFFFF); // 14% white

  // ───────── Text ─────────
  static const textPrimary = Colors.white;
  static const textMuted = Color(0xFF8E93B3);
  static const onGradient = Color(0xFF06081A); // gradient button text

  // ───────── Glow (background halo) ─────────
  static const violetGlow = Color(0x667C5CFF); // 40%
  static const cyanGlow = Color(0x2E22E4FF); // 18%

  // ───────── Icon tints (type icons ke background) ─────────
  static const violetTint = Color(0x597C5CFF); // 35%
  static const cyanTint = Color(0x4022E4FF); // 25%
  static const mintTint = Color(0x403DFFB0);
  static const coralTint = Color(0x40FF5C7A);
  static const amberTint = Color(0x40FFB84D);

  // ───────── Controls ─────────
  static const toggleOff = Color(0xFF343A58);
  static const dotInactive = Color(0xFF3A4062);

  // ───────── QR ─────────
  static const qrDark = Color(0xFF0B0E1A);
  static const qrLight = Colors.white;

  // ───────── Nutrition grades (A → E) ─────────
  static const nutritionGrades = <Color>[
    Color(0xFF3DFFB0), // A
    Color(0xFF9AF06A), // B
    Color(0xFFFFB84D), // C
    Color(0xFFFF8C3C), // D
    Color(0xFFFF5C7A), // E
  ];

  // ───────── Gradients ─────────
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [violet, cyan],
  );

  static const warmGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [coral, amber],
  );

  static const mintGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [mint, cyan],
  );

  // Home hero card (soft violet → cyan)
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x807C5CFF), Color(0x4022E4FF)],
  );

  // Background halo (AppScaffold)
  static const bgGlow = RadialGradient(
    center: Alignment(0.9, -1.05),
    radius: 1.1,
    colors: [violetGlow, Colors.transparent],
  );
}