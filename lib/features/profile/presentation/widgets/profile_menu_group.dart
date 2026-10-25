import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Item model representing a single row in [ProfileMenuGroup].
class ProfileMenuItem {
  const ProfileMenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingValue,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailingValue;
  final bool isDestructive;
}

/// A clean borderless grouped card section with pure white surface background.
class ProfileMenuGroup extends StatelessWidget {
  const ProfileMenuGroup({
    super.key,
    required this.sectionTitle,
    required this.items,
  });

  final String sectionTitle;
  final List<ProfileMenuItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Label
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
          child: Text(
            sectionTitle,
            style: AppTypography.labelSmall.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),

        // Borderless Pure White Card Container with subtle ambient shadow
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.borderMd,
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (context, index) => Divider(
              height: 1,
              thickness: 1,
              indent: 52,
              color: AppColors.border.withValues(alpha: 0.6),
            ),
            itemBuilder: (context, index) {
              final item = items[index];
              return InkWell(
                onTap: item.onTap,
                borderRadius: _getItemBorderRadius(index, items.length),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      // Icon
                      Icon(
                        item.icon,
                        size: 20,
                        color: item.isDestructive
                            ? AppColors.statusError
                            : AppColors.textPrimary,
                      ),
                      const SizedBox(width: AppSpacing.md),

                      // Title
                      Expanded(
                        child: Text(
                          item.title,
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: item.isDestructive
                                ? AppColors.statusError
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),

                      // Optional Trailing Value (e.g. "Indonesia", "Light")
                      if (item.trailingValue != null) ...[
                        Text(
                          item.trailingValue!,
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],

                      // Trailing Arrow
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: item.isDestructive
                            ? AppColors.statusError.withValues(alpha: 0.5)
                            : AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  BorderRadius _getItemBorderRadius(int index, int total) {
    if (total == 1) {
      return AppRadius.borderMd;
    }
    if (index == 0) {
      return const BorderRadius.vertical(top: Radius.circular(AppRadius.md));
    }
    if (index == total - 1) {
      return const BorderRadius.vertical(bottom: Radius.circular(AppRadius.md));
    }
    return BorderRadius.zero;
  }
}
