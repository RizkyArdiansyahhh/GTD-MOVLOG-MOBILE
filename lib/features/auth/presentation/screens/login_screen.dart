import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/gtd_box_icon.dart';
import '../../../../shared/widgets/gtd_button.dart';
import '../../../../shared/widgets/gtd_card.dart';
import '../../../../shared/widgets/gtd_text_field.dart';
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

  Future<void> _submitForm() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    ref.read(loginNotifierProvider.notifier).reset();

    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    await ref.read(loginNotifierProvider.notifier).login(username, password);

    if (mounted) {
      final state = ref.read(loginNotifierProvider);
      if (state.hasValue && state.value == true) {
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
    if (value == null || value.trim().isEmpty) {
      return 'Email or Username is required';
    }
    if (value.contains('@') && !value.contains('.')) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Password is required';
    }
    if (value.trim().length < 4) {
      return 'Password must be at least 4 characters';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(loginNotifierProvider);
    final isLoading = loginState.isLoading;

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
                            color: AppColors.statusError.withValues(alpha: 0.1),
                            borderColor: AppColors.statusError.withValues(
                              alpha: 0.3,
                            ),
                            padding: AppSpacing.paddingMd,
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  color: AppColors.statusError,
                                  size: 22,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    loginState.error.toString(),
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: AppColors.statusError,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],

                        // Success Banner (Simulated UX success)
                        if (loginState.value == true) ...[
                          GtdCard(
                            color: AppColors.statusSuccess.withValues(
                              alpha: 0.1,
                            ),
                            borderColor: AppColors.statusSuccess.withValues(
                              alpha: 0.3,
                            ),
                            padding: AppSpacing.paddingMd,
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_outline_rounded,
                                  color: AppColors.statusSuccess,
                                  size: 22,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Login successful! (Simulated UI State)',
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: AppColors.statusSuccess,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],

                        // Email / Username Field
                        GtdTextField(
                          hint: 'Enter Email',
                          controller: _usernameController,
                          keyboardType: TextInputType.emailAddress,
                          enabled: !isLoading,
                          validator: _validateUsername,
                        ),

                        const SizedBox(height: AppSpacing.md),

                        // Password Field
                        GtdTextField(
                          hint: 'Password',
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          enabled: !isLoading,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: AppColors.primary,
                              size: 20,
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

                        const SizedBox(height: AppSpacing.lg),

                        // Footer Link (Don't have an account? Register)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Don't have an account? ",
                              style: AppTypography.labelSmall,
                            ),
                            GestureDetector(
                              onTap: () {
                                // Register handler placeholder
                              },
                              child: Text(
                                'Register',
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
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
