import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTypography {
  /// Synced by [AppState] whenever Dyslexia Mode toggles or loads so every
  /// screen using [AppTypography] switches cleanly between Nunito & Lexend.
  static bool isDyslexic = false;

  static TextStyle _base({
    required double fontSize,
    required FontWeight fontWeight,
    double? letterSpacing,
    double? height,
  }) {
    if (isDyslexic) {
      return GoogleFonts.lexend(
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: (letterSpacing ?? 0.0) + 0.35,
        height: height != null ? (height + 0.08) : 1.4,
      );
    }
    return GoogleFonts.nunito(
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  // Duolingo-inspired rounded, plump, friendly typography (Nunito, or Lexend in Dyslexia Mode)
  // with clear visual hierarchy: Display (w900) -> Title (w800/w700) -> Body (w600) -> Label (w800)
  static TextStyle get displayLarge => _base(
        fontSize: 32,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.4,
        height: 1.18,
      );

  static TextStyle get displayMedium => _base(
        fontSize: 26,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.3,
        height: 1.22,
      );

  static TextStyle get displaySmall => _base(
        fontSize: 23,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
        height: 1.25,
      );

  static TextStyle get titleLarge => _base(
        fontSize: 20.5,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.1,
        height: 1.28,
      );

  static TextStyle get titleMedium => _base(
        fontSize: 17.5,
        fontWeight: FontWeight.w800,
        height: 1.32,
      );

  static TextStyle get titleSmall => _base(
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        height: 1.35,
      );

  // Healthy, easy-to-read body text (w600 so UI never looks thin or spindly)
  static TextStyle get bodyLarge => _base(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.55,
      );

  static TextStyle get bodyMedium => _base(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.45,
      );

  static TextStyle get bodySmall => _base(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
      );

  static TextStyle get labelLarge => _base(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.2,
      );

  static TextStyle get labelMedium => _base(
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.25,
      );

  static TextStyle get labelSmall => _base(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.3,
      );

  static TextStyle get quote => isDyslexic
      ? GoogleFonts.lexend(
          fontSize: 16,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.4,
          height: 1.65,
        )
      : GoogleFonts.lora(
          fontSize: 16.5,
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w500,
          height: 1.55,
        );

  // Accessible Dyslexia-Friendly Typography (Lexend scale)
  static TextStyle dyslexicHeading = GoogleFonts.lexend(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    letterSpacing: 0.5,
    height: 1.4,
  );

  static TextStyle dyslexicBody = GoogleFonts.lexend(
    fontSize: 17,
    fontWeight: FontWeight.normal,
    letterSpacing: 0.8,
    wordSpacing: 2.0,
    height: 1.8,
  );

  static TextStyle getReadingBodyStyle({
    required bool isDyslexic,
    required double fontSize,
    Color? color,
    FontWeight? fontWeight,
  }) {
    if (isDyslexic) {
      return GoogleFonts.lexend(
        fontSize: fontSize,
        fontWeight: fontWeight ?? FontWeight.w400,
        color: color ?? AppColors.inkDark,
        letterSpacing: 0.8,
        wordSpacing: 2.0,
        height: 1.85,
      );
    }
    return GoogleFonts.lora(
      fontSize: fontSize,
      fontWeight: fontWeight ?? FontWeight.w500,
      color: color ?? AppColors.inkDark,
      letterSpacing: 0.15,
      wordSpacing: 1.2,
      height: 1.75,
    );
  }
}
