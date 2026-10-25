import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_card.dart';

/// Presentation section widget supporting multiple photo uploads and thumbnail list preview.
class ReportPhotoSection extends StatelessWidget {
  const ReportPhotoSection({
    super.key,
    required this.photoPaths,
    required this.onAddPhotoPressed,
    required this.onRemovePhotoPressed,
  });

  final List<String> photoPaths;
  final VoidCallback onAddPhotoPressed;
  final Function(int index) onRemovePhotoPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  'UNGGAH FOTO LAPORAN',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const Text(
                  ' *',
                  style: TextStyle(color: AppColors.statusError),
                ),
              ],
            ),
            if (photoPaths.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: AppRadius.borderPill,
                ),
                child: Text(
                  '${photoPaths.length} Foto Terlampir',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(height: AppSpacing.sm),

        // Horizontal List of Add Trigger Box + Photo Thumbnails
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              // Add Photo Trigger Box
              GestureDetector(
                onTap: onAddPhotoPressed,
                child: GtdCard(
                  color: AppColors.background,
                  borderColor: AppColors.border,
                  padding: EdgeInsets.zero,
                  child: SizedBox(
                    width: 110,
                    height: 100,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add_a_photo_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Tambah Foto',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Render Captured Photo Thumbnails
              ...List.generate(photoPaths.length, (index) {
                return Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.md),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: AppRadius.borderMd,
                        child: Container(
                          width: 120,
                          height: 100,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: AppRadius.borderMd,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Visual Simulation Icon for Captured Photo
                              Icon(
                                index % 2 == 0
                                    ? Icons.directions_boat_filled_rounded
                                    : Icons.local_shipping_rounded,
                                size: 48,
                                color: Colors.white70,
                              ),
                              Positioned(
                                bottom: AppSpacing.xs,
                                left: AppSpacing.xs,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    borderRadius: AppRadius.borderPill,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.statusSuccess,
                                        size: 10,
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        'Foto #${index + 1}',
                                        style: AppTypography.labelSmall
                                            .copyWith(
                                              color: Colors.white,
                                              fontSize: 9,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Top-Right Close Button to Remove Photo
                      Positioned(
                        top: -8,
                        right: -8,
                        child: GestureDetector(
                          onTap: () => onRemovePhotoPressed(index),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: AppColors.statusError,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}
