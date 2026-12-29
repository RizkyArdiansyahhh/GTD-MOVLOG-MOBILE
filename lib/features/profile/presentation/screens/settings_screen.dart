import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../../shared/widgets/gtd_card.dart';
import '../providers/profile_providers.dart';
import '../widgets/logout_dialog.dart';

/// Settings Screen ("Pengaturan Application") displaying preferences and app info.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _notificationsEnabled = true;

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await LogoutDialog.show(context);
    if (confirmed == true && context.mounted) {
      final success = await ref.read(logoutNotifierProvider.notifier).logout();
      if (success && context.mounted) {
        context.go('/login');
      }
    }
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature belum tersedia (Segera Hadir).'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(AppIcons.arrowBack, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Pengaturan',
          style: AppTypography.headlineMedium.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.paddingLg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // SECTION: Tampilan
              Text(
                'TAMPILAN & NOTIFIKASI',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              GtdCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        AppIcons.palette,
                        color: AppColors.primary,
                      ),
                      title: const Text('Tema Aplikasi'),
                      trailing: Text(
                        'System Default',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      onTap: () => _showComingSoon(context, 'Pengaturan Tema'),
                    ),
                    const Divider(height: 1, color: AppColors.border),
                    SwitchListTile(
                      secondary: const Icon(
                        AppIcons.notification,
                        color: AppColors.primary,
                      ),
                      title: const Text('Notifikasi Operasional'),
                      subtitle: Text(
                        'Terima pemberitahuan tugas & unloading',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      activeColor: AppColors.secondary,
                      activeTrackColor: AppColors.primary,
                      value: _notificationsEnabled,
                      onChanged: (val) {
                        setState(() {
                          _notificationsEnabled = val;
                        });
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // SECTION: Aplikasi
              Text(
                'TENTANG APLIKASI',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              GtdCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        AppIcons.info,
                        color: AppColors.primary,
                      ),
                      title: const Text('Versi Aplikasi'),
                      trailing: Text(
                        'v1.0.0-dev',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.border),
                    ListTile(
                      leading: const Icon(
                        AppIcons.domain,
                        color: AppColors.primary,
                      ),
                      title: const Text('Tentang GTD Logistics'),
                      trailing: Text(
                        'Segera Hadir',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      onTap: () =>
                          _showComingSoon(context, 'Informasi Perusahaan'),
                    ),
                    const Divider(height: 1, color: AppColors.border),
                    ListTile(
                      leading: const Icon(
                        AppIcons.privacyTip,
                        color: AppColors.primary,
                      ),
                      title: const Text('Kebijakan Privasi'),
                      trailing: Text(
                        'Segera Hadir',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      onTap: () =>
                          _showComingSoon(context, 'Kebijakan Privasi'),
                    ),
                    const Divider(height: 1, color: AppColors.border),
                    ListTile(
                      leading: const Icon(
                        AppIcons.gavel,
                        color: AppColors.primary,
                      ),
                      title: const Text('Syarat & Ketentuan'),
                      trailing: Text(
                        'Segera Hadir',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      onTap: () =>
                          _showComingSoon(context, 'Syarat & Ketentuan'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // SECTION: Akun & Sesi
              Text(
                'AKUN & SESI',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              GtdButton(
                label: 'Keluar dari Akun',
                variant: GtdButtonVariant.outline,
                icon: const Icon(
                  AppIcons.logout,
                  size: AppIconSize.action,
                  color: AppColors.statusError,
                ),
                onPressed: () => _handleLogout(context, ref),
              ),

              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}
