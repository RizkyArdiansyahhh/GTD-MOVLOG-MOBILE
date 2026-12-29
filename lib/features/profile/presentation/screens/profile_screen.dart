import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_error_state.dart';
import '../../../../shared/widgets/gtd_loading.dart';
import '../providers/profile_providers.dart';
import '../widgets/logout_dialog.dart';
import '../widgets/profile_menu_group.dart';
import '../widgets/profile_user_card.dart';

/// Clean minimalist user profile screen with grouped card navigation.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await LogoutDialog.show(context);
    if (confirmed == true && context.mounted) {
      final success = await ref.read(logoutNotifierProvider.notifier).logout();
      if (success && context.mounted) {
        context.go('/login');
      }
    }
  }

  void _showThemeSelectionSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih Tema Aplikasi',
                  style: AppTypography.headlineMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(
                    AppIcons.lightMode,
                    color: AppColors.primary,
                  ),
                  title: const Text('Light Mode (Default)'),
                  trailing: const Icon(
                    AppIcons.success,
                    color: AppColors.primary,
                    fill: 1.0,
                    weight: 500.0,
                  ),
                  onTap: () => Navigator.pop(context),
                ),
                ListTile(
                  leading: const Icon(
                    AppIcons.darkMode,
                    color: AppColors.textSecondary,
                  ),
                  title: const Text('Dark Mode (Segera Hadir)'),
                  onTap: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Dark Mode akan tersedia pada update berikutnya.',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(
                    AppIcons.contrast,
                    color: AppColors.textSecondary,
                  ),
                  title: const Text('Ikuti Sistem Perangkat'),
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text(
          'Profile',
          style: AppTypography.headlineMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async => ref.invalidate(profileProvider),
        child: profileAsync.when(
          data: (profile) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Clean User Info Card
                  ProfileUserCard(profile: profile),

                  const SizedBox(height: AppSpacing.lg),

                  // 2. Section: Account
                  ProfileMenuGroup(
                    sectionTitle: 'Account',
                    items: [
                      ProfileMenuItem(
                        hugeIcon: HugeIcons.strokeRoundedUser,
                        title: 'Manage Profile',
                        onTap: () => context.push('/profile/manage'),
                      ),
                      ProfileMenuItem(
                        hugeIcon: HugeIcons.strokeRoundedLockPassword,
                        title: 'Password & Security',
                        onTap: () => context.push('/profile/security'),
                      ),
                      ProfileMenuItem(
                        hugeIcon: HugeIcons.strokeRoundedNotification01,
                        title: 'Notifications',
                        onTap: () => context.push('/profile/notifications'),
                      ),
                      ProfileMenuItem(
                        hugeIcon: HugeIcons.strokeRoundedLanguageCircle,
                        title: 'Language',
                        trailingValue: 'Indonesia',
                        onTap: () => context.push('/profile/language'),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // 3. Section: Preferences
                  ProfileMenuGroup(
                    sectionTitle: 'Preferences',
                    items: [
                      ProfileMenuItem(
                        hugeIcon: HugeIcons.strokeRoundedInformationCircle,
                        title: 'About Us',
                        onTap: () => context.push('/profile/about'),
                      ),
                      ProfileMenuItem(
                        hugeIcon: HugeIcons.strokeRoundedSun01,
                        title: 'Theme',
                        trailingValue: 'Light',
                        onTap: () => _showThemeSelectionSheet(context),
                      ),
                      ProfileMenuItem(
                        hugeIcon: HugeIcons.strokeRoundedClipboard,
                        title: 'Operational Assignments',
                        onTap: () => context.go('/assignments'),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // 4. Section: Support
                  ProfileMenuGroup(
                    sectionTitle: 'Support',
                    items: [
                      ProfileMenuItem(
                        hugeIcon: HugeIcons.strokeRoundedHelpCircle,
                        title: 'Help Center',
                        onTap: () => context.push('/profile/help'),
                      ),
                      ProfileMenuItem(
                        hugeIcon: HugeIcons.strokeRoundedLogout01,
                        title: 'Logout',
                        isDestructive: true,
                        onTap: () => _handleLogout(context, ref),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            );
          },
          loading: () => const Center(
            child: GtdLoading(message: 'Memuat profil pengguna...'),
          ),
          error: (err, _) {
            final isAuthError = err is ApiException &&
                (err.statusCode == 401 || err.statusCode == 403);
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.paddingLg,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GtdErrorState(
                    title: 'Gagal Memuat Profil',
                    message: isAuthError
                        ? 'Sesi Anda telah kedaluwarsa atau belum terautentikasi (Unauthorized). Silakan login kembali.'
                        : err.toString(),
                    retryLabel: isAuthError ? 'Login Kembali' : 'Try Again',
                    onRetry: () async {
                      if (isAuthError) {
                        await ref.read(logoutNotifierProvider.notifier).logout();
                        if (context.mounted) {
                          context.go('/login');
                        }
                      } else {
                        ref.invalidate(profileProvider);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _handleLogout(context, ref),
                      icon: const Icon(
                        AppIcons.logout,
                        color: AppColors.statusError,
                      ),
                      label: const Text(
                        'Logout / Keluar',
                        style: TextStyle(
                          color: AppColors.statusError,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.statusError),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
