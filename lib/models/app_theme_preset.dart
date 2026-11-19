import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../app/theme/app_colors.dart';
import '../shared/widgets/blur_dissolve_transition.dart';

enum ThemeInterfaceStyle {
  classic,
  medieval,
  plague,
  cozy,
  snowy,
  forest,
  celestial,
  sakura,
  atlantis,
}

class AppThemePreset {
  final String id;
  final String name;
  final String description;
  final String eraTag;
  final IconData icon;
  final int gemPrice;
  final Color primary;
  final Color secondary;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  // Optional rich custom dark-mode palette (falls back to cohesive dark tint if omitted)
  final Color? darkPrimary;
  final Color? darkSecondary;
  final Color? darkBackground;
  final Color? darkSurface;
  final Color? darkSurfaceElevated;
  final Color? darkBorder;
  final Color? darkAccent;
  final ThemeInterfaceStyle interfaceStyle;
  /// Optional living-map biome key ('emerald_woods', 'sakura_koi', 'savannah', 'arctic_aurora', 'coral_lagoon')
  final String? biomeId;
  /// Short feature tags shown in the Themes Shop (e.g. 'Full Oak Trees', 'Deer & Fireflies')
  final List<String> mapFeatures;
  bool isOwned;
  bool isDownloaded;
  double downloadProgress;

  bool get isLivingBiome => biomeId != null && biomeId!.isNotEmpty;

  AppThemePreset({
    required this.id,
    required this.name,
    required this.description,
    required this.eraTag,
    this.icon = Icons.auto_stories_rounded,
    required this.gemPrice,
    required this.primary,
    required this.secondary,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    this.darkPrimary,
    this.darkSecondary,
    this.darkBackground,
    this.darkSurface,
    this.darkSurfaceElevated,
    this.darkBorder,
    this.darkAccent,
    this.interfaceStyle = ThemeInterfaceStyle.classic,
    this.biomeId,
    this.mapFeatures = const [],
    this.isOwned = false,
    this.isDownloaded = false,
    this.downloadProgress = 0.0,
  });

  /// High-contrast primary accent color for icons, borders, and active controls
  /// in either light or dark mode.
  Color effectivePrimary({required bool isDarkMode}) {
    if (!isDarkMode) return primary;
    if (darkPrimary != null) return darkPrimary!;
    // Ensure dark-mode primary is always vibrant and legible on dark surfaces
    return primary.computeLuminance() < 0.22 ? accent : primary;
  }

  /// High-contrast secondary color for light or dark mode.
  Color effectiveSecondary({required bool isDarkMode}) {
    if (!isDarkMode) return secondary;
    return darkSecondary ?? secondary;
  }

  /// High-contrast decorative accent color for light or dark mode.
  Color effectiveAccent({required bool isDarkMode}) {
    if (!isDarkMode) return accent;
    return darkAccent ?? accent;
  }

  /// Computes mathematically optimal WCAG contrast foreground (dark ink or white) on [bg].
  static Color contrastOn(Color bg, {Color darkInk = const Color(0xFF111318)}) {
    final bgLum = bg.computeLuminance();
    final darkLum = darkInk.computeLuminance();
    final whiteRatio = (1.0 + 0.05) / (bgLum + 0.05);
    final darkRatio = (bgLum + 0.05) / (darkLum + 0.05);
    return darkRatio >= whiteRatio ? darkInk : Colors.white;
  }

  ThemeData toThemeData({bool isDarkMode = false, bool isDyslexicFont = false}) {
    final effectiveBackground = isDarkMode
        ? (darkBackground ?? const Color(0xFF121417))
        : background;
    final effectiveSurface = isDarkMode
        ? (darkSurface ?? const Color(0xFF1C1F24))
        : surface;
    final effectiveSurfaceElevated = isDarkMode
        ? (darkSurfaceElevated ?? const Color(0xFF252930))
        : surfaceElevated;
    final effectiveBorder = isDarkMode
        ? (darkBorder ?? const Color(0xFF333842))
        : border;
    final resolvedPrimary = effectivePrimary(isDarkMode: isDarkMode);
    final resolvedSecondary = effectiveSecondary(isDarkMode: isDarkMode);
    final resolvedOnPrimary = contrastOn(
      resolvedPrimary,
      darkInk: isDarkMode ? effectiveBackground : const Color(0xFF14161A),
    );
    final resolvedOnSecondary = contrastOn(
      resolvedSecondary,
      darkInk: isDarkMode ? effectiveBackground : const Color(0xFF14161A),
    );

    final isDark = isDarkMode;

    final effectiveTextPrimary = isDark
        ? const Color(0xFFF6F4FA)
        : (textPrimary.computeLuminance() < 0.25 ? textPrimary : const Color(0xFF1A1C19));
    final effectiveTextSecondary = isDark
        ? const Color(0xFFC8C5D6)
        : (textSecondary.computeLuminance() < 0.36 ? textSecondary : const Color(0xFF4A534E));

    // Responsive rounded typography: Nunito by default, Lexend in Dyslexia Mode
    final TextStyle headingBase = isDyslexicFont
        ? GoogleFonts.lexend(fontWeight: FontWeight.w800, letterSpacing: 0.15)
        : GoogleFonts.nunito(fontWeight: FontWeight.w900, letterSpacing: -0.25);
    final TextStyle bodyBase = isDyslexicFont
        ? GoogleFonts.lexend(fontWeight: FontWeight.w500, letterSpacing: 0.25)
        : GoogleFonts.nunito(fontWeight: FontWeight.w600);

    final builtTextTheme = TextTheme(
      displayLarge: headingBase.copyWith(fontSize: 32, color: effectiveTextPrimary),
      displayMedium: headingBase.copyWith(fontSize: 26, color: effectiveTextPrimary),
      displaySmall: headingBase.copyWith(fontSize: 22, fontWeight: FontWeight.w800, color: effectiveTextPrimary),
      titleLarge: headingBase.copyWith(fontSize: 19, fontWeight: FontWeight.w800, color: effectiveTextPrimary),
      titleMedium: bodyBase.copyWith(fontSize: 16.5, fontWeight: FontWeight.w800, color: effectiveTextPrimary),
      titleSmall: bodyBase.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700, color: effectiveTextPrimary),
      bodyLarge: bodyBase.copyWith(fontSize: 17.5, color: effectiveTextPrimary),
      // bodyMedium drives DefaultTextStyle in Material/Scaffold/Dialogs — keep crisp primary ink!
      bodyMedium: bodyBase.copyWith(fontSize: 15, color: effectiveTextPrimary),
      bodySmall: bodyBase.copyWith(fontSize: 13, color: effectiveTextSecondary),
      labelLarge: bodyBase.copyWith(fontSize: 14.5, fontWeight: FontWeight.w800, color: resolvedPrimary),
      labelMedium: bodyBase.copyWith(fontSize: 12.5, fontWeight: FontWeight.w800, color: effectiveTextPrimary),
      labelSmall: bodyBase.copyWith(fontSize: 11, fontWeight: FontWeight.w800, color: effectiveTextSecondary),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      fontFamily: bodyBase.fontFamily,
      scaffoldBackgroundColor: effectiveBackground,
      canvasColor: effectiveSurface,
      dividerColor: effectiveBorder,
      colorScheme: ColorScheme(
        brightness: isDark ? Brightness.dark : Brightness.light,
        primary: resolvedPrimary,
        onPrimary: resolvedOnPrimary,
        secondary: resolvedSecondary,
        onSecondary: resolvedOnSecondary,
        error: AppColors.energyRed,
        onError: Colors.white,
        surface: effectiveSurface,
        onSurface: effectiveTextPrimary,
        onSurfaceVariant: effectiveTextSecondary,
        outline: effectiveBorder,
        surfaceContainerHighest: effectiveSurfaceElevated,
      ),
      textTheme: builtTextTheme,
      iconTheme: IconThemeData(color: effectiveTextPrimary),
      primaryIconTheme: IconThemeData(color: resolvedOnPrimary),
      appBarTheme: AppBarTheme(
        backgroundColor: effectiveBackground,
        foregroundColor: effectiveTextPrimary,
        iconTheme: IconThemeData(color: effectiveTextPrimary),
        titleTextStyle: builtTextTheme.titleLarge,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: effectiveSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(interfaceStyle == ThemeInterfaceStyle.cozy ? 28 : 24),
          side: BorderSide(
            color: effectiveBorder,
            width: 2.0,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: resolvedPrimary,
          foregroundColor: resolvedOnPrimary,
          elevation: 2,
          side: id == 'theme_the_la_mancha'
              ? BorderSide(color: effectiveBorder, width: 2.0)
              : BorderSide.none,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(interfaceStyle == ThemeInterfaceStyle.cozy ? 26 : 20),
          ),
          textStyle: headingBase.copyWith(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: resolvedPrimary,
          side: BorderSide(color: resolvedPrimary, width: 2.0),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(interfaceStyle == ThemeInterfaceStyle.cozy ? 26 : 20),
          ),
          textStyle: bodyBase.copyWith(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: resolvedPrimary,
          textStyle: bodyBase.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: effectiveSurface,
        hintStyle: bodyBase.copyWith(fontSize: 13.5, color: effectiveTextSecondary),
        labelStyle: bodyBase.copyWith(fontSize: 13.5, color: effectiveTextSecondary),
        floatingLabelStyle: bodyBase.copyWith(fontSize: 13, fontWeight: FontWeight.w800, color: resolvedPrimary),
        prefixIconColor: resolvedPrimary,
        suffixIconColor: effectiveTextSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: effectiveBorder, width: 1.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: effectiveBorder, width: 1.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: resolvedPrimary, width: 2.2),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: effectiveSurface,
        selectedColor: resolvedPrimary,
        secondarySelectedColor: resolvedPrimary,
        checkmarkColor: resolvedOnPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        side: BorderSide(color: effectiveBorder, width: 1.5),
        labelStyle: bodyBase.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: effectiveTextPrimary),
        secondaryLabelStyle: bodyBase.copyWith(fontSize: 12.5, fontWeight: FontWeight.w800, color: resolvedOnPrimary),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: effectiveSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: builtTextTheme.titleLarge,
        contentTextStyle: builtTextTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: effectiveBorder, width: 1.5),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: effectiveSurface,
        surfaceTintColor: Colors.transparent,
        textStyle: builtTextTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: effectiveBorder, width: 1.2),
        ),
      ),
      listTileTheme: ListTileThemeData(
        textColor: effectiveTextPrimary,
        iconColor: resolvedPrimary,
        subtitleTextStyle: builtTextTheme.bodySmall,
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: Colors.transparent,
        labelColor: resolvedOnPrimary,
        unselectedLabelColor: effectiveTextSecondary,
        labelStyle: bodyBase.copyWith(fontSize: 12.5, fontWeight: FontWeight.w800),
        unselectedLabelStyle: bodyBase.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? effectiveSurfaceElevated : const Color(0xFF1F242D),
        contentTextStyle: bodyBase.copyWith(
          color: isDark ? effectiveTextPrimary : Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
        actionTextColor: resolvedPrimary,
        behavior: SnackBarBehavior.floating,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: resolvedPrimary.withValues(alpha: isDark ? 0.65 : 0.45),
            width: 1.6,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: effectiveSurface,
        modalBackgroundColor: effectiveSurface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: effectiveBorder,
        thickness: 1.2,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: BlurDissolvePageTransitionsBuilder(),
          TargetPlatform.iOS: BlurDissolvePageTransitionsBuilder(),
          TargetPlatform.windows: BlurDissolvePageTransitionsBuilder(),
          TargetPlatform.macOS: BlurDissolvePageTransitionsBuilder(),
          TargetPlatform.linux: BlurDissolvePageTransitionsBuilder(),
          TargetPlatform.fuchsia: BlurDissolvePageTransitionsBuilder(),
        },
      ),
    );
  }

  /// Theme-compliant success color that guarantees zero green in Snowy/Ice theme,
  /// zero green/blue in Pink theme, and pure harmony in Medieval/Plague/Cozy/new realms.
  Color get successColor {
    if (interfaceStyle == ThemeInterfaceStyle.snowy) {
      return const Color(0xFF00A8CC);
    }
    if (id == 'theme_cute_meadow' || interfaceStyle == ThemeInterfaceStyle.sakura) {
      return const Color(0xFFE91E63);
    }
    if (interfaceStyle == ThemeInterfaceStyle.medieval) {
      return const Color(0xFFD4A338);
    }
    if (interfaceStyle == ThemeInterfaceStyle.plague) {
      return const Color(0xFFC77DFF);
    }
    if (interfaceStyle == ThemeInterfaceStyle.cozy) {
      return const Color(0xFFE28442);
    }
    if (interfaceStyle == ThemeInterfaceStyle.celestial) {
      return const Color(0xFF5B7FFF);
    }
    if (interfaceStyle == ThemeInterfaceStyle.atlantis) {
      return const Color(0xFF14B8A6);
    }
    return primary;
  }
}
