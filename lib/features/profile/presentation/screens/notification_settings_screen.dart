import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Screen allowing the user to configure push and operational notification preferences.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _newAssignments = true;
  bool _shipmentUpdates = true;
  bool _dispatcherMessages = true;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(AppIcons.arrowBack, size: AppIconSize.action),
          color: AppColors.textPrimary,
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Notifications',
          style: AppTypography.headlineMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Operational Alerts Section
            _buildSection(
              title: 'Notifikasi Penugasan & Operasional',
              children: [
                _buildSwitchRow(
                  title: 'Penugasan Baru',
                  subtitle:
                      'Terima notifikasi saat ada shipment atau tugas baru yang ditugaskan.',
                  value: _newAssignments,
                  onChanged: (val) => setState(() => _newAssignments = val),
                ),
                const Divider(height: 1, color: AppColors.border),
                _buildSwitchRow(
                  title: 'Update Status Shipment',
                  subtitle:
                      'Pemberitahuan perubahan status container, kapal, dan checkpoint.',
                  value: _shipmentUpdates,
                  onChanged: (val) => setState(() => _shipmentUpdates = val),
                ),
                const Divider(height: 1, color: AppColors.border),
                _buildSwitchRow(
                  title: 'Pesan dari Dispatcher',
                  subtitle:
                      'Pemberitahuan instruksi prioritas dari tim pengawas pelabuhan.',
                  value: _dispatcherMessages,
                  onChanged: (val) => setState(() => _dispatcherMessages = val),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.lg),

            // Sound & Vibration Section
            _buildSection(
              title: 'Suara & Getar',
              children: [
                _buildSwitchRow(
                  title: 'Suara Notifikasi',
                  subtitle: 'Mainkan nada dering saat notifikasi masuk',
                  value: _soundEnabled,
                  onChanged: (val) => setState(() => _soundEnabled = val),
                ),
                const Divider(height: 1, color: AppColors.border),
                _buildSwitchRow(
                  title: 'Getaran',
                  subtitle:
                      'Getarkan perangkat untuk peringatan tugas mendesak',
                  value: _vibrationEnabled,
                  onChanged: (val) => setState(() => _vibrationEnabled = val),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
          child: Text(
            title,
            style: AppTypography.labelSmall.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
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
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Switch.adaptive(
            value: value,
            activeColor: AppColors.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
