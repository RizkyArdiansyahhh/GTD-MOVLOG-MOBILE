import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_error_state.dart';
import '../../../../shared/widgets/gtd_loading.dart';
import '../../../assignments/presentation/providers/assignment_providers.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../../sync/presentation/widgets/sync_status_banner.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/dashboard_active_task_card.dart';
import '../widgets/dashboard_quick_actions.dart';
import '../widgets/dashboard_recent_tasks_card.dart';
import '../widgets/dashboard_summary_card.dart';

/// Ultra-clean, premium Light Theme Dashboard screen matching reference design:
/// - Top Dual-Pill Header (Profile info on left, Shift Aktif badge on right)
/// - "Track Your Package" Search Bar with QR/Barcode scanner icon
/// - Vibrant Green Hero Active Task Card with 3D isometric cargo boxes
/// - 4 Squircle Quick Action buttons (Tugas, Lokasi, Laporan, Panduan)
/// - Operational Summary Metrics
/// - Recent Shipping card list with circular package status icons
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  void _refreshDashboard(WidgetRef ref) {
    ref.invalidate(dashboardSummaryProvider);
    ref.invalidate(recentActivitiesProvider);
    ref.invalidate(profileProvider);
    ref.invalidate(assignmentListProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final activitiesAsync = ref.watch(recentActivitiesProvider);
    final profileAsync = ref.watch(profileProvider);
    final activeAssignment = ref.watch(activeAssignmentProvider);

    final profile = profileAsync.valueOrNull;
    final userName = profile?.fullName ?? 'Petugas Lapangan';
    final userShift = profile?.currentShift ?? 'Shift Aktif';
    final userArea = profile?.assignedArea ?? 'GTD Logistics';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => _refreshDashboard(ref),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Dual-Pill Header (User pill on left, Shift Status pill on right)
                Row(
                  children: [
                    // Left Pill: User Profile Card
                    Expanded(
                      child: InkWell(
                        onTap: () => context.go('/profile'),
                        borderRadius: BorderRadius.circular(30),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: AppColors.border,
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.textPrimary.withValues(
                                  alpha: 0.04,
                                ),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              // Avatar Circle
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryVariant,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.border,
                                    width: 1.5,
                                  ),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.person_rounded,
                                    size: 22,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              // Name & Subtitle
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      userName,
                                      style: AppTypography.headlineMedium
                                          .copyWith(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      '$userShift • $userArea',
                                      style: AppTypography.labelSmall.copyWith(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    // Right Pill: Shift Status Badge (replaces coins pill, matching mockup shape)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: AppColors.border, width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.textPrimary.withValues(
                              alpha: 0.04,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.statusSuccess,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Shift Aktif',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.statusSuccess,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.md),

                // Operational Sync Banner
                const SyncStatusBanner(),

                const SizedBox(height: AppSpacing.sm),

                // 2. "Track Your Package" Search Bar
                InkWell(
                  onTap: () => context.go('/assignments'),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border, width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.textPrimary.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          size: 22,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Track Your Package / Cari Resi...',
                            style: AppTypography.bodyMedium.copyWith(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 22,
                            color: AppColors.primary,
                          ),
                          onPressed: () => context.go('/assignments'),
                          splashRadius: 20,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: AppSpacing.md),

                // 3. Hero Feature Card (Vibrant Green with 3D Cargo Boxes)
                DashboardActiveTaskCard(
                  assignmentId: activeAssignment?.id,
                  waybillNumber: activeAssignment?.assignmentNumber,
                  route: activeAssignment != null
                      ? '${activeAssignment.cargoName ?? activeAssignment.title} • ${activeAssignment.location}'
                      : null,
                  status: activeAssignment?.status ?? 'in_transit',
                ),

                const SizedBox(height: AppSpacing.lg),

                // 4. Quick Action Grid (4 Squircle buttons: Tugas, Lokasi, Laporan, Panduan)
                const DashboardQuickActions(),

                const SizedBox(height: AppSpacing.lg),

                // 5. Section: Ringkasan Kerja (Metrics)
                _buildSectionHeader('RINGKASAN KERJA'),
                const SizedBox(height: 8),
                summaryAsync.when(
                  data: (summary) => DashboardSummaryCard(summary: summary),
                  loading: () => const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Center(
                      child: GtdLoading(message: 'Memuat ringkasan...'),
                    ),
                  ),
                  error: (err, _) => GtdErrorState(
                    title: 'Gagal Memuat Ringkasan',
                    message: err.toString(),
                    onRetry: () => ref.invalidate(dashboardSummaryProvider),
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),

                // 6. Section: Recent Shipping / Penugasan Terbaru
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PENUGASAN TERBARU',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.6,
                          ),
                        ),
                        Text(
                          'Recent Shipping',
                          style: AppTypography.headlineMedium.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () => context.go('/assignments'),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            Text(
                              'Lihat Semua',
                              style: AppTypography.bodyMedium.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                activitiesAsync.when(
                  data: (activities) =>
                      DashboardRecentTasksCard(activities: activities),
                  loading: () => const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Center(
                      child: GtdLoading(message: 'Memuat penugasan...'),
                    ),
                  ),
                  error: (err, _) => GtdErrorState(
                    title: 'Gagal Memuat Penugasan',
                    message: err.toString(),
                    onRetry: () => ref.invalidate(recentActivitiesProvider),
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: AppTypography.labelSmall.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.textSecondary,
        letterSpacing: 0.6,
      ),
    );
  }
}
