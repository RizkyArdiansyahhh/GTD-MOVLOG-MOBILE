import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../../shared/widgets/gtd_card.dart';

/// Screen displayed upon successful activity report submission matching prototype.
class ReportSuccessScreen extends StatelessWidget {
  const ReportSuccessScreen({
    super.key,
    required this.assignmentId,
    required this.activityId,
  });

  final String assignmentId;
  final String activityId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: AppSpacing.paddingLg,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - (AppSpacing.lg * 2),
                ),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const Spacer(),

                      // Top Green Checkmark Badge
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: AppColors.statusSuccess.withValues(
                            alpha: 0.15,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: AppColors.statusSuccess,
                          size: 36,
                        ),
                      ),

                      const SizedBox(height: AppSpacing.md),

                      // Title
                      Text(
                        'Laporan Berhasil Terkirim',
                        textAlign: TextAlign.center,
                        style: AppTypography.displayLarge.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),

                      const SizedBox(height: AppSpacing.xs),

                      // Subtitle matching prototype text
                      Text(
                        'Terima kasih atas kontribusi Anda. Data telah tercatat dengan aman di sistem pusat.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),

                      const SizedBox(height: AppSpacing.lg),

                      // Summary Card
                      GtdCard(
                        padding: AppSpacing.paddingMd,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'RINGKASAN LAPORAN',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            const Divider(height: 1, color: AppColors.border),
                            const SizedBox(height: AppSpacing.sm),
                            _buildSummaryRow(
                              'TIPE LAPORAN',
                              'Unloading Process',
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _buildSummaryRow(
                              'LOKASI',
                              'Pelabuhan Tanjung Priok, Dermaga 12',
                              icon: Icons.location_on_outlined,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _buildSummaryRow(
                              'WAKTU TERKIRIM',
                              '19 Jun 2024, 12:26 WIB',
                              icon: Icons.access_time_rounded,
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),
                      const SizedBox(height: AppSpacing.md),

                      // Primary Action: Kembali ke Dashboard
                      GtdButton(
                        label: 'KEMBALI KE DASHBOARD',
                        onPressed: () {
                          context.go('/dashboard');
                        },
                      ),

                      const SizedBox(height: AppSpacing.sm),

                      // Secondary Action: Lihat Detail Laporan
                      GtdButton(
                        label: 'LIHAT DETAIL LAPORAN',
                        variant: GtdButtonVariant.outline,
                        onPressed: () {
                          context.go('/assignments');
                        },
                      ),

                      const SizedBox(height: AppSpacing.xs),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {IconData? icon}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.textSecondary,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                value,
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppColors.primary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(icon, size: 16, color: AppColors.textSecondary),
            ],
          ],
        ),
      ],
    );
  }
}
