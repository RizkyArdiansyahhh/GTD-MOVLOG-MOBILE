import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';

/// Minimal foundation placeholder screen to verify Theme, Router, and Riverpod setup.
class FoundationPlaceholderScreen extends ConsumerWidget {
  const FoundationPlaceholderScreen({
    super.key,
    this.title = AppConstants.appName,
    this.icon = AppIcons.shipment,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingMd),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(icon, size: 64, color: AppColors.primary),
              const SizedBox(height: AppConstants.paddingMd),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppConstants.paddingSm),
              Text(
                'Module Under Development (Mock Data Phase)',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppConstants.paddingLg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.paddingMd),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: AppColors.statusSuccess,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: AppConstants.paddingSm),
                          Text(
                            'Status: Screen Ready for Phase 4',
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.paddingSm),
                      Text(
                        'UI layout, design system components, and Riverpod state readiness enabled.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
