import 'package:flutter/material.dart';

/// Centralized color tokens for GTD Logistics Mobile App.
///
/// Preserves GTD MOVLOG core brand colors while adding structured surface,
/// neutral ink, and soft tonal semantic tokens inspired by modern super-apps.
abstract class AppColors {
  /// Primary Brand Color - GTD Deep Navy (#1C2D44)
  static const Color primary = Color(0xFF1C2D44);

  /// Darker variant of Primary Color (#111C2B)
  static const Color primaryVariant = Color(0xFF111C2B);

  /// Soft tonal container for Primary Navy (#EEF3F9)
  static const Color primarySoft = Color(0xFFEEF3F9);

  /// Secondary Accent Color - GTD Gold / Yellow (#F8C944)
  static const Color secondary = Color(0xFFF8C944);

  /// Secondary Variant Color (#E0B236)
  static const Color secondaryVariant = Color(0xFFE0B236);

  /// Soft tonal container for Secondary Yellow (#FEF9E7)
  static const Color secondarySoft = Color(0xFFFEF9E7);

  /// Pure white surface for cards, bottom sheets, and modals (#FFFFFF)
  static const Color surface = Color(0xFFFFFFFF);

  /// Subtle secondary surface for nested containers and inputs (#F8FAFC)
  static const Color surfaceSubtle = Color(0xFFF8FAFC);

  /// Muted surface for disabled states and skeleton placeholders (#F1F5F9)
  static const Color surfaceMuted = Color(0xFFF1F5F9);

  /// Soft outer tray surface matching Shipment List & Detail cards (#F5F6F8)
  static const Color surfaceTray = Color(0xFFF5F6F8);

  /// Main screen background color (Clean warm slate off-white #F4F6F9)
  static const Color background = Color(0xFFF4F6F9);

  /// High-emphasis primary text color (GTD Deep Navy #1C2D44)
  static const Color textPrimary = Color(0xFF1C2D44);

  /// Body copy ink (#334155)
  static const Color textBody = Color(0xFF334155);

  /// Secondary metadata text color (Slate 500 #64748B)
  static const Color textSecondary = Color(0xFF64748B);

  /// Muted / hint / disabled text color (Slate 400 #94A3B8)
  static const Color textMuted = Color(0xFF94A3B8);

  /// Standard border color (Slate 200 #E2E8F0)
  static const Color border = Color(0xFFE2E8F0);

  /// High-contrast subtle border for crisp white/slate surfaces (Slate 300 #CBD5E1)
  static const Color borderStrong = Color(0xFFCBD5E1);

  /// Ultra-subtle hairline divider color (Slate 100 #EEF2F6)
  static const Color borderSubtle = Color(0xFFEEF2F6);

  // Semantic Status Tokens
  static const Color statusPending = Color(0xFFF8C944);
  static const Color statusWarning = Color(0xFFD97706);
  static const Color statusWarningSoft = Color(0xFFFEF3C7);

  static const Color statusInTransit = Color(0xFF2563EB);
  static const Color statusInTransitSoft = Color(0xFFDBEAFE);

  static const Color statusSuccess = Color(0xFF10B981);
  static const Color statusSuccessDark = Color(0xFF059669);
  static const Color statusSuccessSoft = Color(0xFFD1FAE5);

  static const Color statusError = Color(0xFFEF4444);
  static const Color statusErrorDark = Color(0xFFDC2626);
  static const Color statusErrorSoft = Color(0xFFFEE2E2);
}
