import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Landing / Splash Screen matching the exact GTD prototype design image.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryVariant,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Hero Image Background with Primary Color Duotone Tint
          ColorFiltered(
            colorFilter: const ColorFilter.mode(
              AppColors.primary,
              BlendMode.color,
            ),
            child: Image.asset(
              'assets/images/hero.webp',
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),
          ),

          // 2. Primary Color Semi-Transparent Overlay Layer
          Container(color: AppColors.primary.withValues(alpha: 0.72)),

          // 3. Foreground Content (Title, Subtitle & Action Buttons)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                children: [
                  const Spacer(flex: 3),

                  // Title Text: Global Trans Djaya
                  Text(
                    'Global Trans Djaya',
                    textAlign: TextAlign.center,
                    style: AppTypography.displayLarge.copyWith(
                      color: AppColors.surface,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Subtitle Text
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    child: Text(
                      'Your trusted partner for end-to-end logistics solutions. Driven by safety, efficiency, and reliability, we ensure every shipment supports your growth and success.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.surface.withValues(alpha: 0.85),
                        height: 1.5,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),

                  const Spacer(flex: 4),

                  // Bottom Action Buttons matching Prototype Image
                  Container(
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.borderMd,
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        // Register Button (Gold Fill)
                        Expanded(
                          child: Material(
                            color: AppColors.secondary,
                            borderRadius: AppRadius.borderSm,
                            child: InkWell(
                              borderRadius: AppRadius.borderSm,
                              onTap: () => context.go('/login'),
                              child: Center(
                                child: Text(
                                  'Register',
                                  style: AppTypography.buttonText.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Sign in Button (White Fill)
                        Expanded(
                          child: Material(
                            color: AppColors.surface,
                            borderRadius: AppRadius.borderSm,
                            child: InkWell(
                              borderRadius: AppRadius.borderSm,
                              onTap: () => context.go('/login'),
                              child: Center(
                                child: Text(
                                  'Sign in',
                                  style: AppTypography.buttonText.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
