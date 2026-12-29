import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Item model representing a single row in [ProfileMenuGroup].
class ProfileMenuItem {
  const ProfileMenuItem({
    this.icon,
    this.hugeIcon,
    required this.title,
    required this.onTap,
    this.trailingValue,
    this.isDestructive = false,
  }) : assert(icon != null || hugeIcon != null);

  final IconData? icon;
  final List<List<dynamic>>? hugeIcon;
  final String title;
  final VoidCallback onTap;
  final String? trailingValue;
  final bool isDestructive;
}

/// A clean grouped card section with 16px radius and minimalist HugeIcons.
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
            style: AppTypography.titleSmall.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ),

        // 16px Card Container with subtle border and ambient shadow
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: AppRadius.borderCard,
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (context, index) => const Divider(
              height: 1,
              thickness: 1,
              indent: 50,
              endIndent: 16,
              color: Color(0xFFF1F5F9),
            ),
            itemBuilder: (context, index) {
              final item = items[index];
              final iconColor = item.isDestructive
                  ? AppColors.statusErrorDark
                  : AppColors.primary;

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
                      if (item.hugeIcon != null)
                        HugeIcon(
                          icon: item.hugeIcon!,
                          size: 20,
                          strokeWidth: 1.9,
                          color: iconColor,
                        )
                      else if (item.icon != null)
                        Icon(item.icon!, size: 20, color: iconColor),
                      const SizedBox(width: 14),

                      // Title
                      Expanded(
                        child: Text(
                          item.title,
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: item.isDestructive
                                ? AppColors.statusErrorDark
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),

                      // Optional Trailing Value (e.g. "Indonesia", "Light")
                      if (item.trailingValue != null) ...[
                        Text(
                          item.trailingValue!,
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],

                      // Trailing Arrow
                      Icon(
                        AppIcons.chevronRight,
                        size: 18,
                        color: item.isDestructive
                            ? AppColors.statusError.withValues(alpha: 0.5)
                            : AppColors.textMuted,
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
      return AppRadius.borderCard;
    }
    if (index == 0) {
      return const BorderRadius.vertical(top: Radius.circular(AppRadius.card));
    }
    if (index == total - 1) {
      return const BorderRadius.vertical(
        bottom: Radius.circular(AppRadius.card),
      );
    }
    return BorderRadius.zero;
  }
}
