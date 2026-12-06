import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Centralized border radius and elevation shadow tokens for GTD Logistics Mobile App.
abstract class AppRadius {
  /// Extra small border radius (6.0) for compact tags
  static const double sm = 6.0;

  /// Small-medium border radius (10.0) for input fields, buttons, inner tiles
  static const double xs = 10.0;

  /// Medium border radius (14.0) for standard cards and dialogs
  static const double md = 14.0;

  /// Primary Card border radius (16.0) — Gojek-inspired 14–18px sweet spot
  static const double card = 16.0;

  /// Large border radius (18.0) for hero cards and prominent containers
  static const double lg = 18.0;

  /// Extra large border radius (24.0) for bottom sheets and modal headers
  static const double xl = 24.0;

  /// Pill border radius (50.0) for rounded status badges and filter chips
  static const double pill = 50.0;

  // BorderRadius objects
  static const BorderRadius borderSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius borderXs = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius borderMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius borderCard = BorderRadius.all(
    Radius.circular(card),
  );
  static const BorderRadius borderLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius borderXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius borderPill = BorderRadius.all(
    Radius.circular(pill),
  );
}

/// Subtle, soft ambient shadow presets for modern card hierarchy.
abstract class AppShadows {
  /// Soft ambient shadow for standard surface cards
  static List<BoxShadow> get card => [
    BoxShadow(
      color: AppColors.primary.withValues(alpha: 0.04),
      blurRadius: 12,
      spreadRadius: 0,
      offset: const Offset(0, 3),
    ),
  ];

  /// Slightly deeper shadow for elevated interactive cards and sticky bars
  static List<BoxShadow> get elevated => [
    BoxShadow(
      color: AppColors.primary.withValues(alpha: 0.07),
      blurRadius: 18,
      spreadRadius: 0,
      offset: const Offset(0, 6),
    ),
  ];

  /// Hero card shadow with brand navy tint
  static List<BoxShadow> get hero => [
    BoxShadow(
      color: AppColors.primary.withValues(alpha: 0.22),
      blurRadius: 20,
      spreadRadius: 0,
      offset: const Offset(0, 8),
    ),
  ];
}
