import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/app_state_service.dart';

/// PulseIQ-inspired dark theme color palette and VS Code / Antigravity IDE style palette
class DuebitsColors {
  DuebitsColors._();

  static bool get _useOriginalColors {
    // If setting is false, use original PulseIQ colors
    if (!AppStateService().isAntigravityTheme.value) return true;
    // Force original theme colors for the mock interview prep section
    if (AppStateService().sidebarTab.value == 'interview') return true;
    return false;
  }

  // Backgrounds
  static Color get bgVoid => _useOriginalColors ? const Color(0xFF060B16) : const Color(0xFF141414);
  static Color get bgSidebar => _useOriginalColors ? const Color(0xFF0A0F1E) : const Color(0xFF1C1C1C);
  static Color get bgSurface => _useOriginalColors ? const Color(0xA60B1120) : const Color(0xFF1E1E1E);
  static Color get bgCard => _useOriginalColors ? const Color(0x800E1528) : const Color(0xFF252526);
  static Color get bgCardHover => _useOriginalColors ? const Color(0x99121A30) : const Color(0xFF2D2D2D);
  static Color get bgElevated => _useOriginalColors ? const Color(0x73141C34) : const Color(0xFF333333);
  static Color get bgInput => _useOriginalColors ? const Color(0x08FFFFFF) : const Color(0xFF2D2D2D);

  // Primary Accent (Green in PulseIQ, Sky Blue in Antigravity IDE)
  static Color get greenPri => _useOriginalColors ? const Color(0xFF12F7A6) : const Color(0xFF38BDF8);
  static Color get greenPriSoft => _useOriginalColors ? const Color(0x1412F7A6) : const Color(0x1438BDF8);
  static Color get greenPriGlow => _useOriginalColors ? const Color(0x1F12F7A6) : const Color(0x1F38BDF8);
  static Color get greenPriMid => _useOriginalColors ? const Color(0x3312F7A6) : const Color(0x3338BDF8);

  // Secondary — Purple
  static Color get purple => const Color(0xFF8B5CF6);
  static Color get purpleSoft => const Color(0x148B5CF6);
  static Color get purpleGlow => const Color(0x1F8B5CF6);

  // Blue
  static Color get blue => _useOriginalColors ? const Color(0xFF3B82F6) : const Color(0xFF38BDF8);
  static Color get blueSoft => _useOriginalColors ? const Color(0x143B82F6) : const Color(0x1438BDF8);

  // Emerald
  static Color get emerald => const Color(0xFF10B981);
  static Color get emeraldSoft => const Color(0x1410B981);
  static Color get emeraldGlow => const Color(0x2610B981);

  // Rose
  static Color get rose => const Color(0xFFF43F5E);
  static Color get roseSoft => const Color(0x14F43F5E);

  // Orange
  static Color get orange => const Color(0xFFF97316);
  static Color get orangeSoft => const Color(0x14F97316);
  static Color get orangeGlow => const Color(0x1FF97316);

  // Amber
  static Color get amber => const Color(0xFFFBBF24);
  static Color get amberSoft => const Color(0x14FBBF24);

  // Sky
  static Color get sky => const Color(0xFF38BDF8);
  static Color get skySoft => const Color(0x1438BDF8);

  // Red
  static Color get red => const Color(0xFFEF4444);
  static Color get redSoft => const Color(0x14EF4444);
  static Color get redGlow => const Color(0x1FEF4444);

  // Pink
  static Color get pink => const Color(0xFFEC4899);
  static Color get pinkSoft => const Color(0x14EC4899);
  static Color get pinkGlow => const Color(0x1FEC4899);

  // Text
  static Color get textPrimary => _useOriginalColors ? const Color(0xF2FFFFFF) : const Color(0xFFFFFFFF);
  static Color get textSecondary => _useOriginalColors ? const Color(0x8CFFFFFF) : const Color(0xFFCCCCCC);
  static Color get textMuted => _useOriginalColors ? const Color(0x52FFFFFF) : const Color(0xFF888888);
  static Color get textDim => _useOriginalColors ? const Color(0x24FFFFFF) : const Color(0xFF555555);

  // Borders
  static Color get border => _useOriginalColors ? const Color(0x0FFFFFFF) : const Color(0xFF2D2D2D);
  static Color get borderHover => _useOriginalColors ? const Color(0x1AFFFFFF) : const Color(0xFF3E3E3E);
  static Color get borderActive => _useOriginalColors ? const Color(0x24FFFFFF) : const Color(0xFF38BDF8);

  // Per-phase accent colors
  static List<Color> get phaseAccents => [greenPri, purple, emerald, pink];
  static List<Color> get phaseSoft => [
    greenPriSoft,
    purpleSoft,
    emeraldSoft,
    pinkSoft,
  ];
  static List<Color> get phaseGlow => [
    greenPriGlow,
    purpleGlow,
    emeraldGlow,
    pinkGlow,
  ];

  // Tag colors by tagClass
  static Color tagBg(String tagClass) {
    switch (tagClass) {
      case 't-lc':
        return greenPriSoft;
      case 't-kunal':
        return purpleSoft;
      case 't-proj':
        return skySoft;
      case 't-apply':
        return roseSoft;
      case 't-dsa':
        return emeraldSoft;
      case 't-prep':
        return amberSoft;
      case 't-goal':
        return greenPriSoft;
      case 't-java':
        return orangeSoft;
      case 't-spring':
        return greenPriSoft;
      case 't-db':
        return blueSoft;
      case 't-interview':
        return amberSoft;
      case 't-devops-concept':
        return purpleSoft;
      case 't-devops-tool':
        return blueSoft;
      case 't-devops-project':
        return emeraldSoft;
      case 't-devops-interview':
        return amberSoft;
      default:
        return greenPriSoft;
    }
  }

  static Color tagFg(String tagClass) {
    switch (tagClass) {
      case 't-lc':
        return greenPri;
      case 't-kunal':
        return purple;
      case 't-proj':
        return sky;
      case 't-apply':
        return rose;
      case 't-dsa':
        return emerald;
      case 't-prep':
        return amber;
      case 't-goal':
        return greenPri;
      case 't-java':
        return orange;
      case 't-spring':
        return greenPri;
      case 't-db':
        return blue;
      case 't-interview':
        return amber;
      case 't-devops-concept':
        return purple;
      case 't-devops-tool':
        return blue;
      case 't-devops-project':
        return emerald;
      case 't-devops-interview':
        return amber;
      default:
        return greenPri;
    }
  }
}

class DuebitsTheme {
  DuebitsTheme._();

  static ThemeData get dark {
    final base = ThemeData.dark();
    return base.copyWith(
      scaffoldBackgroundColor: DuebitsColors.bgVoid,
      colorScheme: ColorScheme.dark(
        primary: DuebitsColors.greenPri,
        secondary: DuebitsColors.purple,
        surface: DuebitsColors.bgSurface,
        onPrimary: DuebitsColors.bgVoid,
        onSecondary: Colors.white,
        onSurface: DuebitsColors.textPrimary,
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: DuebitsColors.textPrimary,
        displayColor: DuebitsColors.textPrimary,
      ),
      cardColor: DuebitsColors.bgCard,
      dividerColor: DuebitsColors.border,
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(
          const Color(0x12FFFFFF),
        ),
        thickness: WidgetStateProperty.all(5),
        radius: const Radius.circular(3),
      ),
    );
  }
}
