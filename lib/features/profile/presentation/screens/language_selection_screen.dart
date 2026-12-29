import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Screen allowing the user to select the preferred app language.
class LanguageSelectionScreen extends StatefulWidget {
  const LanguageSelectionScreen({super.key});

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  String _selectedLanguage = 'id';

  final List<Map<String, String>> _languages = [
    {
      'code': 'id',
      'name': 'Bahasa Indonesia',
      'native': 'Bahasa Indonesia',
      'badge': 'ID',
    },
    {
      'code': 'en',
      'name': 'English',
      'native': 'English (United States)',
      'badge': 'EN',
    },
  ];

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
          'Language',
          style: AppTypography.headlineMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Container(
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
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _languages.length,
            separatorBuilder: (context, index) =>
                const Divider(height: 1, color: AppColors.border, indent: 52),
            itemBuilder: (context, index) {
              final lang = _languages[index];
              final isSelected = _selectedLanguage == lang['code'];

              return InkWell(
                onTap: () {
                  setState(() => _selectedLanguage = lang['code']!);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Bahasa diubah ke ${lang['name']}.'),
                      backgroundColor: AppColors.primary,
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 1),
                    ),
                  );
                  Future.delayed(const Duration(milliseconds: 300), () {
                    if (context.mounted) context.pop();
                  });
                },
                borderRadius: index == 0
                    ? const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.md),
                      )
                    : const BorderRadius.vertical(
                        bottom: Radius.circular(AppRadius.md),
                      ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      GtdIconBadge(
                        icon: AppIcons.translate,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        backgroundColor: isSelected
                            ? AppColors.primarySoft
                            : AppColors.surfaceSubtle,
                        size: 38,
                        iconSize: AppIconSize.form,
                        borderRadius: 11,
                        filled: isSelected,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lang['name']!,
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              lang['native']!,
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isSelected)
                        const Icon(
                          AppIcons.success,
                          color: AppColors.primary,
                          size: AppIconSize.card,
                          fill: 1.0,
                          weight: 500.0,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
