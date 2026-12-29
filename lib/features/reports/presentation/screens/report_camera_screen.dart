import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Camera UI simulation screen matching prototype "Capture" screen.
class ReportCameraScreen extends StatelessWidget {
  const ReportCameraScreen({
    super.key,
    required this.assignmentId,
    required this.activityId,
  });

  final String assignmentId;
  final String activityId;

  void _capturePhoto(BuildContext context) {
    context.pop('mock_captured_photo.jpg');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryVariant,
      body: Stack(
        children: [
          // Simulated Camera Background View (Port & Cargo Containers Visual)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.primary, AppColors.primaryVariant],
                ),
              ),
              child: Opacity(
                opacity: 0.25,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(
                        AppIcons.ship,
                        size: 140,
                        color: AppColors.surface,
                      ),
                      SizedBox(height: AppSpacing.md),
                      Text(
                        'CHINA SHIPPING',
                        style: TextStyle(
                          color: AppColors.surface,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Main Camera Overlay Content
          SafeArea(
            child: Column(
              children: [
                // Top Navigation Bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.primaryVariant.withValues(
                            alpha: 0.5,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(
                            AppIcons.arrowBack,
                            color: AppColors.surface,
                          ),
                          onPressed: () => context.pop(),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        'Ambil Gambar',
                        style: AppTypography.headlineMedium.copyWith(
                          color: AppColors.surface,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Central Focus Reticle Guide
                Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.borderLg,
                    border: Border.all(
                      color: AppColors.surface.withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(
                        AppIcons.cropFree,
                        size: 240,
                        color: AppColors.secondary,
                      ),
                      Text(
                        'Arahkan ke Objek Bukti',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.surface.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Bottom Action Bar: Gallery, Capture Shutter, Switch/Flash
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Secondary Action: Gallery
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.primaryVariant.withValues(
                            alpha: 0.6,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          AppIcons.gallery,
                          color: AppColors.surface,
                          size: AppIconSize.action,
                        ),
                      ),

                      // Primary Shutter Capture Button
                      GestureDetector(
                        onTap: () => _capturePhoto(context),
                        child: Container(
                          width: 72,
                          height: 72,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.surface,
                              width: 3.5,
                            ),
                          ),
                          child: Container(
                            decoration: const BoxDecoration(
                              color: AppColors.secondary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              AppIcons.camera,
                              color: AppColors.primary,
                              size: 30,
                              fill: 1.0,
                              weight: 500.0,
                            ),
                          ),
                        ),
                      ),

                      // Secondary Action: Camera Switch / Flash
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.primaryVariant.withValues(
                            alpha: 0.6,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          AppIcons.flipCamera,
                          color: AppColors.surface,
                          size: AppIconSize.action,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
