import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';

import '../../../../core/constants/error_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/gtd_error_state.dart';
import '../../../../shared/widgets/gtd_loading.dart';
import '../../../assignments/presentation/providers/assignment_providers.dart';
import '../../../notifications/presentation/providers/notification_providers.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/dashboard_active_task_card.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/dashboard_recent_tasks_card.dart';
import '../widgets/dashboard_summary_card.dart';

/// Streamlined Home Screen with a rich navy-to-white header transition,
/// open KPI metrics in the navy hero zone, elevated white active task hero card,
/// and Shipment-consistent `#F5F6F8` soft pill items on pure white.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  static const Key fadeBackdropKey = Key('dashboard_header_fade');

  Future<void> _refreshDashboard(WidgetRef ref) async {
    ref.invalidate(dashboardSummaryProvider);
    ref.invalidate(recentActivitiesProvider);
    ref.invalidate(profileProvider);
    ref.invalidate(assignmentListProvider);

    await Future.wait([
      ref.read(dashboardSummaryProvider.future).then((_) {}, onError: (_) {}),
      ref.read(recentActivitiesProvider.future).then((_) {}, onError: (_) {}),
      ref.read(unreadNotificationCountProvider.notifier).refresh(),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final activitiesAsync = ref.watch(recentActivitiesProvider);
    final profileAsync = ref.watch(profileProvider);
    final activeAssignment = ref.watch(activeAssignmentProvider);
    final unreadNotificationCount = ref.watch(unreadNotificationCountProvider);

    final profile = profileAsync.valueOrNull;
    final userName = profile?.fullName ?? 'Petugas Lapangan';
    final topInset = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Stack(
          children: [
            // Full-bleed hero illustration backdrop (MUNEEF-style) fading smoothly into white
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topInset + 275,
              child: IgnorePointer(
                child: DecoratedBox(
                  key: fadeBackdropKey,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.primary,
                        Color(0xFFF6E9CD),
                        AppColors.surface,
                      ],
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const DecoratedBox(
                        decoration: BoxDecoration(color: Color(0xFFF6E9CD)),
                      ),
                      Image.asset(
                        'assets/images/banner.webp',
                        fit: BoxFit.fitWidth,
                        alignment: Alignment.topCenter,
                        errorBuilder: (_, _, _) => const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.primary,
                                AppColors.primarySoft,
                                AppColors.surface,
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Bottom fade seamlessly into pure white body
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 64,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.0, 0.55, 1.0],
                              colors: [
                                Colors.white.withValues(alpha: 0.0),
                                Colors.white.withValues(alpha: 0.85),
                                AppColors.surface,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            Column(
              children: [
                // 1. Fixed Header floating cleanly over the top of the hero illustration
                DashboardHeader(
                  userName: userName,
                  role: profile?.role,
                  onProfileTap: () => context.go('/profile'),
                  onSyncTap: () => _refreshDashboard(ref),
                  unreadNotificationCount: unreadNotificationCount,
                  hasUnreadNotifications: unreadNotificationCount > 0,
                  onNotificationTap: () => context.push('/notifications'),
                ),

                // 2. Scrollable Dashboard body sliding cleanly up to the header
                Expanded(
                  child: SafeArea(
                    top: false,
                    child: RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () => _refreshDashboard(ref),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          AppSpacing.md,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Showcase space for the hero illustration before the floating card
                            const SizedBox(height: 156),

                            // Pure White Elevated Hero Card overlapping the hero fade
                            DashboardActiveTaskCard(
                              assignment: activeAssignment,
                            ),

                            const SizedBox(height: AppSpacing.sm),

                            OutlinedButton(
                              onPressed: () {
                                showModalBottomSheet<void>(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.white,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(24),
                                    ),
                                  ),
                                  builder: (ctx) {
                                    Future.delayed(
                                      const Duration(milliseconds: 2500),
                                      () {
                                        if (ctx.mounted) {
                                          Navigator.of(ctx).pop();
                                        }
                                      },
                                    );
                                    return SafeArea(
                                      child: SizedBox(
                                        width: double.infinity,
                                        child: Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            24,
                                            12,
                                            24,
                                            24,
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 40,
                                                height: 4,
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0xFFE2E8F0,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                ),
                                              ),
                                              const SizedBox(height: 16),
                                              Lottie.asset(
                                                'assets/lootie/Success.json',
                                                width: 220,
                                                height: 220,
                                                repeat: false,
                                              ),
                                              const SizedBox(height: 12),
                                              const Text(
                                                'Laporan Armada Selesai!',
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                              const SizedBox(height: 12),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                              child: const Text('Test Animasi Lottie'),
                            ),

                            const SizedBox(height: AppSpacing.md),

                            // Clean KPI Summary Card
                            summaryAsync.when(
                              data: (summary) => DashboardSummaryCard(
                                summary: summary,
                                onTap: () => context.go('/assignments'),
                              ),
                              loading: () => const Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: AppSpacing.md,
                                ),
                                child: Center(
                                  child: Text(
                                    'Memuat ringkasan...',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                              error: (err, _) => Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding: AppSpacing.paddingSm,
                                child: GtdErrorState(
                                  title: ErrorConstants.resolveError(err).title,
                                  message: ErrorConstants.resolveError(
                                    err,
                                  ).message,
                                  onRetry: () => _refreshDashboard(ref),
                                ),
                              ),
                            ),

                            const SizedBox(height: AppSpacing.md),

                            // Recent Assignments (`#F5F6F8` soft pill items on pure white)
                            activitiesAsync.when(
                              data: (activities) => DashboardRecentTasksCard(
                                activities: activities,
                                onSeeAllTap: () => context.go('/assignments'),
                              ),
                              loading: () => const Padding(
                                padding: AppSpacing.paddingMd,
                                child: Center(
                                  child: GtdLoading(
                                    message: 'Memuat penugasan...',
                                  ),
                                ),
                              ),
                              error: (err, _) => GtdErrorState(
                                title: ErrorConstants.resolveError(err).title,
                                message: ErrorConstants.resolveError(
                                  err,
                                ).message,
                                onRetry: () => _refreshDashboard(ref),
                              ),
                            ),

                            const SizedBox(height: AppSpacing.lg),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
