import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/error_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_box_icon.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../../shared/widgets/gtd_card.dart';
import '../../../../shared/widgets/gtd_text_field.dart';
import '../../domain/entities/auth_state.dart';
import '../providers/auth_providers.dart';

/// Professional Login Screen matching GTD reference design layout.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _togglePasswordVisibility() {
    setState(() {
      _obscurePassword = !_obscurePassword;
    });
  }

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  Future<void> _submitForm() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final email = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    await ref.read(loginNotifierProvider.notifier).login(email, password);

    if (mounted) {
      final state = ref.read(loginNotifierProvider);
      if (state.isSuccess) {
        final redirect = GoRouterState.of(
          context,
        ).uri.queryParameters['redirect'];
        if (redirect != null &&
            redirect.isNotEmpty &&
            redirect != '/' &&
            redirect != '/login') {
          context.go(redirect);
        } else {
          context.go('/dashboard');
        }
      }
    }
  }

  String? _validateUsername(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return ErrorConstants.emailRequired;
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return ErrorConstants.emailInvalid;
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return ErrorConstants.passwordRequired;
    }
    if (trimmed.length < 4) {
      return ErrorConstants.passwordMinLength;
    }
    return null;
  }

  IconData _resolveErrorIcon(AppErrorCategory category) {
    switch (category) {
      case AppErrorCategory.network:
        return Icons.wifi_off_rounded;
      case AppErrorCategory.auth:
      case AppErrorCategory.permission:
        return Icons.lock_outline_rounded;
      case AppErrorCategory.rateLimit:
        return Icons.timer_outlined;
      case AppErrorCategory.validation:
      case AppErrorCategory.server:
      case AppErrorCategory.unknown:
        return AppIcons.error;
    }
  }

  void _onInputChanged(String _) {
    ref.read(loginNotifierProvider.notifier).clearError();
  }

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(loginNotifierProvider);
    final globalAuthState = ref.watch(globalAuthProvider);
    final isLoading = loginState.isLoading;
    final showSessionExpiredBanner = !loginState.hasError &&
        !loginState.isSuccess &&
        globalAuthState.status == AuthStatus.authRequired;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Top Deep Navy Header Section with 3D Cargo Box Icon
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  SizedBox(height: AppSpacing.md),
                  GtdBoxIcon(size: 64, color: AppColors.surface),
                  SizedBox(height: AppSpacing.md),
                ],
              ),
            ),

            // White Curved Sheet Container
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: AppSpacing.paddingLg,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: AppSpacing.md),

                        // Title
                        Text(
                          'Welcome Back',
                          textAlign: TextAlign.center,
                          style: AppTypography.displayLarge.copyWith(
                            fontSize: 26,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: AppSpacing.xs),

                        // Subtitle
                        Text(
                          'Continue your smart harvest journey with GTD Logistics.',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),

                        const SizedBox(height: AppSpacing.lg),

                        // Error Banner if Login Failed
                        if (loginState.hasError) ...[
                          GtdCard(
                            color: AppColors.statusError.withValues(alpha: 0.08),
                            borderColor: AppColors.statusError.withValues(
                              alpha: 0.35,
                            ),
                            padding: AppSpacing.paddingMd,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  _resolveErrorIcon(loginState.error!.category),
                                  color: AppColors.statusError,
                                  size: AppIconSize.card,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        loginState.error!.title,
                                        style: AppTypography.titleSmall.copyWith(
                                          color: AppColors.statusError,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        loginState.error!.message,
                                        style: AppTypography.bodySmall.copyWith(
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      if (loginState.error!.hint != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          loginState.error!.hint!,
                                          style:
                                              AppTypography.labelSmall.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => ref
                                      .read(loginNotifierProvider.notifier)
                                      .clearError(),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(
                                    Icons.close,
                                    size: 18,
                                    color: AppColors.textSecondary,
                                  ),
                                  tooltip: 'Tutup pesan error',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],

                        // Email Field
                        GtdTextField(
                          hint: 'Enter Email',
                          controller: _usernameController,
                          keyboardType: TextInputType.emailAddress,
                          enabled: !isLoading,
                          onChanged: _onInputChanged,
                          validator: _validateUsername,
                        ),

                        const SizedBox(height: AppSpacing.md),

                        // Password Field
                        GtdTextField(
                          hint: 'Password',
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          enabled: !isLoading,
                          onChanged: _onInputChanged,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? AppIcons.visibilityOff
                                  : AppIcons.visibility,
                              color: AppColors.primary,
                              size: AppIconSize.form,
                            ),
                            onPressed: _togglePasswordVisibility,
                          ),
                          validator: _validatePassword,
                        ),

                        const SizedBox(height: AppSpacing.sm),

                        // Options Row (Remember Me Checkbox & Forgot Password)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: _rememberMe,
                                  onChanged: (val) {
                                    setState(() {
                                      _rememberMe = val ?? false;
                                    });
                                  },
                                  activeColor: AppColors.primary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                Text(
                                  'Remember me',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            TextButton(
                              onPressed: () {
                                // Forgot password handler placeholder
                              },
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'Forgot Password',
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: AppSpacing.lg),

                        // Primary Action Button ("Sign in")
                        GtdButton(
                          label: 'Sign in',
                          isLoading: isLoading,
                          onPressed: isLoading ? null : _submitForm,
                        ),

                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
