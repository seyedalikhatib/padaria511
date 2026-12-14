import 'package:flutter/material.dart';

class AppColors {
  // ---------------------------------------------------------------------------
  // LAYER 1: Brand & Neutral Surfaces (Mercado DIA WCAG AA/AAA)
  // ---------------------------------------------------------------------------
  static const Color diaRed = Color(0xFFC4161C); // Primary brand CTA only
  static const Color diaRedDark = Color(0xFF990F14);
  static const Color diaRedSoft = Color(0xFFFDECEC);

  static const Color background = Color(0xFFF4F6F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF8FAFC);
  static const Color sidebarBg = Color(0xFF181B20);
  static const Color sidebarText = Color(0xFFF1F5F9);
  static const Color sidebarMuted = Color(0xFF94A3B8);
  static const Color border = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  // ---------------------------------------------------------------------------
  // LAYER 2: Operational Metrics (Charts & KPIs — never collide with Weather)
  // ---------------------------------------------------------------------------
  static const Color metricFornada = Color(0xFF334155); // Deep Slate (volume)
  static const Color metricFornadaSoft = Color(0xFFF1F5F9);
  static const Color metricVenda = Color(0xFF15803D); // Emerald (absorvida)
  static const Color metricVendaSoft = Color(0xFFDCFCE7);
  static const Color metricPerda = Color(0xFFE11D48); // Coral-Rose (% Perda)
  static const Color metricPerdaSoft = Color(0xFFFFE4E6);
  static const Color metricGoalLine = Color(0xFF94A3B8); // 15% Meta reference

  // ---------------------------------------------------------------------------
  // LAYER 3: Weather, Temperature & Calendar Context (Day-bands, pins, Diário)
  // ---------------------------------------------------------------------------
  static const Color weatherNormal = Color(0xFF64748B); // Neutral Stone
  static const Color weatherNormalSoft = Color(0xFFF1F5F9);
  static const Color weatherChuva = Color(0xFF0284C7); // Sky Cyan
  static const Color weatherChuvaSoft = Color(0xFFE0F2FE);
  static const Color weatherTempestade = Color(0xFF6D28D9); // Storm Violet
  static const Color weatherTempestadeSoft = Color(0xFFEDE9FE);
  static const Color weatherCalorIntenso = Color(0xFFEA580C); // Solar Flame
  static const Color weatherCalorIntensoSoft = Color(0xFFFFEDD5);
  static const Color calendarFeriado = Color(0xFFD97706); // Golden Amber
  static const Color calendarFeriadoSoft = Color(0xFFFEF3C7);
  static const Color calendarFerias = Color(0xFF0F766E); // Warm Teal
  static const Color calendarFeriasSoft = Color(0xFFCCFBF1);
  static const Color eventIgreja = Color(0xFFC026D3); // Deep Magenta (Local Church Surge)
  static const Color eventIgrejaSoft = Color(0xFFFAE8FF);

  // ---------------------------------------------------------------------------
  // LAYER 4: Alerts & Workflow States (Urgency & Pipeline Progression)
  // ---------------------------------------------------------------------------
  static const Color success = Color(0xFF157347);
  static const Color successSoft = Color(0xFFE8F5EE);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color urgentOrange = Color(0xFFC2410C);
  static const Color urgentOrangeSoft = Color(0xFFFFEDD5);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF1D4ED8);
  static const Color infoSoft = Color(0xFFDBEAFE);
}

/// Constantes ergonômicas (otimizadas para telas curvas 20:9 como OnePlus 12R)
class AppLayout {
  /// Margem horizontal segura para evitar toques perdidos nas bordas curvas
  static const double mobileHorizontalPadding = 16.0;
  static const double minTouchTarget = 48.0;
  static const double desktopSplitBreakpoint = 980.0;
}

/// 7 Standardized Typography Roles (Windows & Android) with tabular numeric alignment
class AppTextStyles {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle heroKpi({Color color = AppColors.textPrimary, bool compact = false}) => TextStyle(
        fontSize: compact ? 22 : 26,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        height: 1.1,
        color: color,
        fontFeatures: tabular,
      );

  static TextStyle screenTitle({bool compact = false}) => TextStyle(
        fontSize: compact ? 18 : 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: AppColors.textPrimary,
      );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.15,
    color: AppColors.textPrimary,
  );

  static const TextStyle itemPrimary = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.25,
  );

  static const TextStyle bodySecondary = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.35,
  );

  static const TextStyle microHeader = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.5,
    color: AppColors.textMuted,
  );

  static TextStyle codePill({Color color = AppColors.textPrimary, double fontSize = 12}) => TextStyle(
        fontFamily: 'monospace',
        fontFamilyFallback: const ['Consolas', 'RobotoMono', 'Courier New'],
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        color: color,
        fontFeatures: tabular,
      );

  static TextStyle metricNumber({Color color = AppColors.textPrimary, double fontSize = 13.5}) => TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        color: color,
        fontFeatures: tabular,
      );
}

class AppTheme {
  static const String appVersion = 'v3.0.0';

  static ThemeData get lightTheme {
    const colorScheme = ColorScheme.light(
      primary: AppColors.diaRed,
      onPrimary: Colors.white,
      primaryContainer: AppColors.diaRedSoft,
      onPrimaryContainer: AppColors.diaRedDark,
      secondary: Color(0xFF334155),
      onSecondary: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.danger,
      onError: Colors.white,
      outline: AppColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      dividerColor: AppColors.border,
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
          letterSpacing: -0.4,
          fontFeatures: AppTextStyles.tabular,
        ),
        titleLarge: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
          color: AppColors.textPrimary,
        ),
        titleMedium: AppTextStyles.sectionTitle,
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.textPrimary,
        ),
        bodySmall: AppTextStyles.bodySecondary,
        labelSmall: AppTextStyles.microHeader,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        margin: EdgeInsets.zero,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.textPrimary,
        secondarySelectedColor: AppColors.textPrimary,
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        checkmarkColor: Colors.white,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.diaRed,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.border),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.diaRed,
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ),
    );
  }
}