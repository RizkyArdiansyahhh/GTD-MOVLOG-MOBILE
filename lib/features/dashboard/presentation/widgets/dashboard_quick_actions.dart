import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// 4 Quick Action squircle buttons matching the reference UI (Price, Point, News, Info)
/// adapted for GTD logistics operational field workers.
class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildActionItem(
          context,
          icon: Icons.inventory_2_outlined,
          label: 'Tugas',
          onTap: () => context.go('/assignments'),
        ),
        _buildActionItem(
          context,
          icon: Icons.location_on_outlined,
          label: 'Lokasi',
          onTap: () => context.go('/assignments'),
        ),
        _buildActionItem(
          context,
          icon: Icons.assignment_turned_in_outlined,
          label: 'Laporan',
          onTap: () {
            // Navigate to assignments or prompt user
            context.go('/assignments');
          },
        ),
        _buildActionItem(
          context,
          icon: Icons.info_outline_rounded,
          label: 'Panduan',
          onTap: () => context.push('/profile/help'),
        ),
      ],
    );
  }

  Widget _buildActionItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Squircle Card
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: AppColors.textPrimary.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Icon(icon, size: 26, color: AppColors.primary),
            ),
          ),
          const SizedBox(height: 8),
          // Label text below
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
