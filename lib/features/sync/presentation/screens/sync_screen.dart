import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../../shared/widgets/gtd_card.dart';
import '../../../../shared/widgets/gtd_section_header.dart';
import '../../../assignments/presentation/providers/assignment_providers.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';
import '../../../master_data/presentation/providers/master_data_providers.dart';
import '../models/sync_ui_state.dart';
import '../providers/sync_ui_providers.dart';

/// Dedicated Synchronization Center Screen ("Sinkronisasi").
///
/// Gives field workers complete clarity over their offline-first queue:
/// - Real-time network & authentication status hero card
/// - Outbox queue summary cards (Antrean Pending, Gagal Sinkron, Status Server)
/// - Last synchronization timestamp
/// - Manual "Sinkronkan Sekarang" trigger delegating safely to [manualSyncActionProvider]
/// - Offline-first operational guarantee guide
class SyncScreen extends ConsumerStatefulWidget {
  const SyncScreen({super.key});

  @override
  ConsumerState<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends ConsumerState<SyncScreen> {
  bool _isManualSyncing = false;

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return 'Belum tercatat di sesi ini';
    final local = dt.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    final sec = local.second.toString().padLeft(2, '0');
    return 'Hari ini, $hour:$min:$sec';
  }

  Future<void> _handleManualSync() async {
    if (_isManualSyncing) return;
    setState(() {
      _isManualSyncing = true;
    });

    final messenger = ScaffoldMessenger.of(context);
    try {
      final syncAction = ref.read(manualSyncActionProvider);
      final result = await syncAction();
      final syncState = ref.read(syncUiStateProvider);
      if (!result.isAuthRequired &&
          syncState.badgeType != SyncUiBadgeType.offline &&
          syncState.badgeType != SyncUiBadgeType.authRequired) {
        await ref.read(masterDataSyncActionProvider)();
      }
      ref.invalidate(assignmentListProvider);
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(recentActivitiesProvider);

      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                result.success ? AppIcons.success : AppIcons.info,
                color: Colors.white,
                size: AppIconSize.status,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  result.success
                      ? 'Sinkronisasi data berhasil dijalankan.'
                      : (result.errorMessage ??
                            'Sinkronisasi belum dapat diselesaikan.'),
                ),
              ),
            ],
          ),
          backgroundColor: result.success
              ? AppColors.statusSuccessDark
              : AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isManualSyncing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final syncState = ref.watch(syncUiStateProvider);
    final isBusy = _isManualSyncing || syncState.isSyncing;
    final canSync =
        syncState.badgeType != SyncUiBadgeType.offline &&
        syncState.badgeType != SyncUiBadgeType.authRequired &&
        !isBusy;

    final heroVisual = _getHeroVisual(syncState.badgeType);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text(
          'Sinkronisasi Data',
          style: AppTypography.headlineMedium.copyWith(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _handleManualSync,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Hero Synchronization Status Card
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md2),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.borderCard,
                    border: Border.all(
                      color: heroVisual.borderColor,
                      width: 1.2,
                    ),
                    boxShadow: AppShadows.card,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: heroVisual.softBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: isBusy
                                ? SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        heroVisual.accentColor,
                                      ),
                                    ),
                                  )
                                : Icon(
                                    heroVisual.icon,
                                    size: 24,
                                    color: heroVisual.accentColor,
                                  ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: heroVisual.softBg,
                                        borderRadius: AppRadius.borderPill,
                                      ),
                                      child: Text(
                                        heroVisual.statusBadgeText,
                                        style: AppTypography.labelSmall
                                            .copyWith(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: heroVisual.accentColor,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  syncState.title,
                                  style: AppTypography.titleLarge,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  syncState.subtitle,
                                  style: AppTypography.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      if (syncState.errorMessage != null &&
                          syncState.errorMessage!.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.sm2),
                          decoration: BoxDecoration(
                            color: AppColors.statusErrorSoft,
                            borderRadius: AppRadius.borderXs,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                AppIcons.error,
                                size: AppIconSize.sm,
                                color: AppColors.statusErrorDark,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  syncState.errorMessage!,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.statusErrorDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: AppSpacing.md),
                      const Divider(height: 1, color: AppColors.borderSubtle),
                      const SizedBox(height: AppSpacing.sm2),

                      Row(
                        children: [
                          const Icon(
                            AppIcons.time,
                            size: AppIconSize.sm,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Sinkronisasi terakhir: ${_formatDateTime(syncState.lastSyncAt)}',
                              style: AppTypography.bodySmall.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppSpacing.md),

                      if (syncState.badgeType == SyncUiBadgeType.authRequired)
                        GtdButton(
                          label: 'Masuk Kembali untuk Sinkronisasi',
                          icon: const Icon(
                            AppIcons.login,
                            size: AppIconSize.action,
                            color: Colors.white,
                          ),
                          onPressed: () => context.go('/login'),
                        )
                      else
                        GtdButton(
                          label: isBusy
                              ? 'Menyinkronkan Data...'
                              : 'Sinkronkan Sekarang',
                          isLoading: isBusy,
                          icon: const Icon(
                            AppIcons.sync,
                            size: AppIconSize.action,
                            color: Colors.white,
                          ),
                          onPressed: canSync ? _handleManualSync : null,
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),

                // 2. Outbox Metrics Summary
                const GtdSectionHeader(
                  overline: 'RINGKASAN ANTREAN OFFLINE',
                  title: 'Status Outbox Lokal',
                ),
                const SizedBox(height: AppSpacing.sm2),

                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        icon: AppIcons.upload,
                        iconColor: syncState.pendingCount > 0
                            ? AppColors.statusInTransit
                            : AppColors.textSecondary,
                        softBg: syncState.pendingCount > 0
                            ? AppColors.statusInTransitSoft
                            : AppColors.surfaceSubtle,
                        value: '${syncState.pendingCount}',
                        label: 'Menunggu Kirim',
                        subtitle: syncState.pendingCount > 0
                            ? 'Tersimpan aman di HP'
                            : 'Tidak ada antrean',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm2),
                    Expanded(
                      child: _buildMetricCard(
                        icon: syncState.failedCount > 0
                            ? AppIcons.warning
                            : AppIcons.checkCircle,
                        iconColor: syncState.failedCount > 0
                            ? AppColors.statusError
                            : AppColors.statusSuccess,
                        softBg: syncState.failedCount > 0
                            ? AppColors.statusErrorSoft
                            : AppColors.statusSuccessSoft,
                        value: '${syncState.failedCount}',
                        label: 'Kendala Kirim',
                        subtitle: syncState.failedCount > 0
                            ? 'Perlu dicek ulang'
                            : 'Semua operasi normal',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.lg),

                // 3. Field Worker Offline Guarantee Card
                const GtdSectionHeader(
                  overline: 'CARA KERJA OFFLINE-FIRST',
                  title: 'Jaminan Keamanan Data Lapangan',
                ),
                const SizedBox(height: AppSpacing.sm2),

                GtdCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      _buildInfoRow(
                        icon: AppIcons.draft,
                        color: AppColors.primary,
                        title: 'Tersimpan Otomatis di Perangkat',
                        description:
                            'Laporan, foto, dan progres bongkar-muat disimpan ke database lokal SQLite terlebih dahulu meskipun tanpa sinyal.',
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.sm2),
                        child: Divider(
                          height: 1,
                          color: AppColors.borderSubtle,
                        ),
                      ),
                      _buildInfoRow(
                        icon: AppIcons.sync,
                        color: AppColors.statusInTransit,
                        title: 'Sinkronisasi Otomatis Saat Online',
                        description:
                            'Begitu perangkat kembali terhubung ke jaringan, aplikasi mengirim antrean secara berurutan di latar belakang.',
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.sm2),
                        child: Divider(
                          height: 1,
                          color: AppColors.borderSubtle,
                        ),
                      ),
                      _buildInfoRow(
                        icon: AppIcons.checkCircle,
                        color: AppColors.statusSuccessDark,
                        title: 'Bebas Duplikasi Data',
                        description:
                            'Setiap laporan dan foto dilindungi kunci idempotensi sehingga aman dikirim ulang tanpa risiko data ganda.',
                      ),
                    ],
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

  Widget _buildMetricCard({
    required IconData icon,
    required Color iconColor,
    required Color softBg,
    required String value,
    required String label,
    required String subtitle,
  }) {
    return GtdCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GtdIconBadge(
                icon: icon,
                color: iconColor,
                backgroundColor: softBg,
                size: 36,
                iconSize: 18,
                borderRadius: 10,
              ),
              Text(
                value,
                style: AppTypography.displayLarge.copyWith(
                  fontSize: 24,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm2),
          Text(label, style: AppTypography.titleSmall),
          const SizedBox(height: 2),
          Text(subtitle, style: AppTypography.bodySmall),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required Color color,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GtdIconBadge(icon: icon, color: color, size: 36, iconSize: 18),
        const SizedBox(width: AppSpacing.sm2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.titleSmall),
              const SizedBox(height: 3),
              Text(description, style: AppTypography.bodySmall),
            ],
          ),
        ),
      ],
    );
  }

  _HeroVisual _getHeroVisual(SyncUiBadgeType type) {
    switch (type) {
      case SyncUiBadgeType.synced:
        return const _HeroVisual(
          icon: AppIcons.success,
          accentColor: AppColors.statusSuccessDark,
          softBg: AppColors.statusSuccessSoft,
          borderColor: Color(0xFFA7F3D0),
          statusBadgeText: 'TERHUBUNG & SINKRON',
        );
      case SyncUiBadgeType.offline:
        return const _HeroVisual(
          icon: AppIcons.offline,
          accentColor: AppColors.textSecondary,
          softBg: AppColors.surfaceMuted,
          borderColor: AppColors.border,
          statusBadgeText: 'MODE OFFLINE',
        );
      case SyncUiBadgeType.syncing:
        return const _HeroVisual(
          icon: AppIcons.sync,
          accentColor: AppColors.statusInTransit,
          softBg: AppColors.statusInTransitSoft,
          borderColor: Color(0xFFBFDBFE),
          statusBadgeText: 'MENYINKRONKAN',
        );
      case SyncUiBadgeType.authRequired:
        return const _HeroVisual(
          icon: AppIcons.lock,
          accentColor: AppColors.statusWarning,
          softBg: AppColors.statusWarningSoft,
          borderColor: Color(0xFFFDE68A),
          statusBadgeText: 'PERLU LOGIN ULANG',
        );
      case SyncUiBadgeType.error:
        return const _HeroVisual(
          icon: AppIcons.error,
          accentColor: AppColors.statusErrorDark,
          softBg: AppColors.statusErrorSoft,
          borderColor: Color(0xFFFECACA),
          statusBadgeText: 'KENDALA JARINGAN',
        );
      case SyncUiBadgeType.warning:
        return const _HeroVisual(
          icon: AppIcons.warning,
          accentColor: AppColors.statusWarning,
          softBg: AppColors.statusWarningSoft,
          borderColor: Color(0xFFFDE68A),
          statusBadgeText: 'PERLU PERHATIAN',
        );
    }
  }
}

class _HeroVisual {
  const _HeroVisual({
    required this.icon,
    required this.accentColor,
    required this.softBg,
    required this.borderColor,
    required this.statusBadgeText,
  });

  final IconData icon;
  final Color accentColor;
  final Color softBg;
  final Color borderColor;
  final String statusBadgeText;
}

