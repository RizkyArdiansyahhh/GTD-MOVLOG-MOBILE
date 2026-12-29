import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Reusable text form field component for GTD Logistics App.
///
/// Supports optional required indicator (`*`), helper description,
/// prefix/suffix icons, and clean validation states.
class GtdTextField extends StatelessWidget {
  const GtdTextField({
    super.key,
    this.label,
    this.hint,
    this.helperText,
    this.isRequired = false,
    this.controller,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.enabled = true,
    this.errorMessage,
    this.onChanged,
    this.maxLines = 1,
  });

  final String? label;
  final String? hint;
  final String? helperText;
  final bool isRequired;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;
  final bool enabled;
  final String? errorMessage;
  final ValueChanged<String>? onChanged;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label!,
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: enabled
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              if (isRequired)
                Text(
                  ' *',
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.statusError,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          if (helperText != null && helperText!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(helperText!, style: AppTypography.bodySmall),
          ],
          const SizedBox(height: AppSpacing.xs2),
        ],
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          enabled: enabled,
          validator: validator,
          onChanged: onChanged,
          maxLines: maxLines,
          style: AppTypography.bodyLarge.copyWith(
            color: enabled ? AppColors.textPrimary : AppColors.textSecondary,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: enabled ? AppColors.surface : AppColors.surfaceMuted,
            hintText: hint,
            hintStyle: AppTypography.bodyMedium.copyWith(
              color: AppColors.textMuted,
            ),
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            errorText: errorMessage,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 13,
            ),
            border: const OutlineInputBorder(
              borderRadius: AppRadius.borderXs,
              borderSide: BorderSide(color: AppColors.border),
            ),
            enabledBorder: const OutlineInputBorder(
              borderRadius: AppRadius.borderXs,
              borderSide: BorderSide(color: AppColors.border),
            ),
            disabledBorder: const OutlineInputBorder(
              borderRadius: AppRadius.borderXs,
              borderSide: BorderSide(color: AppColors.borderSubtle),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: AppRadius.borderXs,
              borderSide: BorderSide(color: AppColors.primary, width: 1.5),
            ),
            errorBorder: const OutlineInputBorder(
              borderRadius: AppRadius.borderXs,
              borderSide: BorderSide(color: AppColors.statusError),
            ),
          ),
        ),
      ],
    );
  }
}
