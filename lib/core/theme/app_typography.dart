import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Centralized typography tokens using Plus Jakarta Sans for GTD Logistics Mobile App.
abstract class AppTypography {
  /// Display Large (28px ExtraBold 800) — Hero numbers & major metrics
  static TextStyle get displayLarge => GoogleFonts.plusJakartaSans(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    height: 1.2,
    color: AppColors.textPrimary,
  );

  /// Headline Medium (20px Bold 700) — Screen titles & primary headers
  static TextStyle get headlineMedium => GoogleFonts.plusJakartaSans(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    height: 1.25,
    color: AppColors.textPrimary,
  );

  /// Title Large (17px Bold 700) — Section & major card titles
  static TextStyle get titleLarge => GoogleFonts.plusJakartaSans(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    height: 1.3,
    color: AppColors.textPrimary,
  );

  /// Title Medium (15px Bold 700) — Card headers & primary item titles
  static TextStyle get titleMedium => GoogleFonts.plusJakartaSans(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
    height: 1.35,
    color: AppColors.textPrimary,
  );

  /// Title Small (13.5px SemiBold 600) — Subheaders & field labels
  static TextStyle get titleSmall => GoogleFonts.plusJakartaSans(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: AppColors.textPrimary,
  );

  /// Body Large (15px Medium 500) — Form inputs & primary content
  static TextStyle get bodyLarge => GoogleFonts.plusJakartaSans(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.45,
    color: AppColors.textPrimary,
  );

  /// Body Medium (13.5px Regular 400) — Standard descriptions & metadata
  static TextStyle get bodyMedium => GoogleFonts.plusJakartaSans(
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.textSecondary,
  );

  /// Body Small (12px Regular 400) — Supporting helper text
  static TextStyle get bodySmall => GoogleFonts.plusJakartaSans(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  /// Label Small (12px SemiBold 600) — Badges, chips, timestamps
  static TextStyle get labelSmall => GoogleFonts.plusJakartaSans(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.textSecondary,
  );

  /// Overline / Section Eyebrow (11px ExtraBold 700, tracked uppercase)
  static TextStyle get overline => GoogleFonts.plusJakartaSans(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.6,
    height: 1.3,
    color: AppColors.textSecondary,
  );

  /// Button Text Style (15px Bold 700)
  static TextStyle get buttonText => GoogleFonts.plusJakartaSans(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
    color: Colors.white,
  );
}
