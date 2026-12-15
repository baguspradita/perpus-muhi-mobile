import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/dependency_injection/injection_container.dart';
import '../../../core/routes/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/usecases/profile_usecases.dart';
import '../../widgets/app_button.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  static const Color _softTealSurface = Color(0xFFF0FDFA);
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isCurrentPasswordHidden = true;
  bool _isNewPasswordHidden = true;
  bool _isConfirmPasswordHidden = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _handleBack(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(RouteNames.profile);
      }
      return;
    }
    Navigator.of(context).maybePop();
  }

  Future<void> _changePassword() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);

    try {
      final useCase = sl<UpdatePasswordUseCase>();
      final result = await useCase(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
        newPasswordConfirmation: _confirmPasswordController.text,
      );

      result.fold(
        (failure) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to change password: ${failure.message}'),
              backgroundColor: AppColors.danger,
            ),
          );
        },
        (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Password changed successfully'),
              backgroundColor: AppColors.success,
            ),
          );
          _handleBack(context);
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('An error occurred: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _buildInputDecoration({
    required String labelText,
    required String hintText,
    required Widget prefixIcon,
    required Widget suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.surfaceContainerLowest,
      constraints: const BoxConstraints(minHeight: AppSpacing.buttonMinHeight),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.inputPaddingHorizontal,
        vertical: AppSpacing.inputPaddingVertical,
      ),
      labelStyle: AppTypography.labelMd.copyWith(
        color: AppColors.onSurfaceVariant,
      ),
      floatingLabelStyle: AppTypography.labelMd.copyWith(
        color: AppColors.focusRing,
      ),
      hintStyle: AppTypography.bodyMd.copyWith(color: AppColors.textMuted),
      errorStyle: AppTypography.bodySm.copyWith(color: AppColors.danger),
      prefixIconColor: WidgetStateColor.resolveWith((states) {
        return states.contains(WidgetState.focused)
            ? AppColors.focusRing
            : AppColors.onSurfaceVariant;
      }),
      suffixIconColor: WidgetStateColor.resolveWith((states) {
        return states.contains(WidgetState.focused)
            ? AppColors.focusRing
            : AppColors.onSurfaceVariant;
      }),
      border: OutlineInputBorder(
        borderRadius: AppRadius.input,
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.input,
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.input,
        borderSide: const BorderSide(color: AppColors.focusRing, width: 2.0),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppRadius.input,
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: AppRadius.input,
        borderSide: const BorderSide(color: AppColors.danger, width: 2.0),
      ),
    );
  }

  Widget _buildVisibilityToggle({
    required bool isHidden,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      tooltip: isHidden ? 'Show password' : 'Hide password',
      icon: Icon(
        isHidden ? Icons.visibility_rounded : Icons.visibility_off_rounded,
        size: 20,
      ),
      onPressed: onPressed,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leadingWidth: 68,
        leading: Center(
          child: _BackButton(onPressed: () => _handleBack(context)),
        ),
        title: const Text('Change Password'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: _softTealSurface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.accentContainer,
                          ),
                        ),
                        child: const Icon(
                          Icons.lock_outline_rounded,
                          color: AppColors.accentText,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Center(
                      child: Text(
                        'Change Your Password',
                        style: AppTypography.headlineMd.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Center(
                      child: Text(
                        'Make sure your new password is strong and easy to remember',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.textMuted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    TextFormField(
                      controller: _currentPasswordController,
                      obscureText: _isCurrentPasswordHidden,
                      textInputAction: TextInputAction.next,
                      style: AppTypography.bodyMd.copyWith(
                        color: AppColors.onSurface,
                      ),
                      decoration: _buildInputDecoration(
                        labelText: 'Current Password',
                        hintText: 'Enter current password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: _buildVisibilityToggle(
                          isHidden: _isCurrentPasswordHidden,
                          onPressed: () {
                            setState(
                              () => _isCurrentPasswordHidden =
                                  !_isCurrentPasswordHidden,
                            );
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Current password cannot be empty';
                        }
                        return null;
                      },
                      onTapOutside: (_) => FocusScope.of(context).unfocus(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _newPasswordController,
                      obscureText: _isNewPasswordHidden,
                      textInputAction: TextInputAction.next,
                      style: AppTypography.bodyMd.copyWith(
                        color: AppColors.onSurface,
                      ),
                      decoration: _buildInputDecoration(
                        labelText: 'New Password',
                        hintText: 'Enter new password',
                        prefixIcon: const Icon(Icons.lock_reset_rounded),
                        suffixIcon: _buildVisibilityToggle(
                          isHidden: _isNewPasswordHidden,
                          onPressed: () {
                            setState(
                              () =>
                                  _isNewPasswordHidden = !_isNewPasswordHidden,
                            );
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'New password cannot be empty';
                        }
                        if (value.length < 8) {
                          return 'Password must be at least 8 characters';
                        }
                        return null;
                      },
                      onTapOutside: (_) => FocusScope.of(context).unfocus(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _isConfirmPasswordHidden,
                      textInputAction: TextInputAction.done,
                      style: AppTypography.bodyMd.copyWith(
                        color: AppColors.onSurface,
                      ),
                      decoration: _buildInputDecoration(
                        labelText: 'Confirm New Password',
                        hintText: 'Repeat new password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: _buildVisibilityToggle(
                          isHidden: _isConfirmPasswordHidden,
                          onPressed: () {
                            setState(
                              () => _isConfirmPasswordHidden =
                                  !_isConfirmPasswordHidden,
                            );
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Password confirmation cannot be empty';
                        }
                        if (value != _newPasswordController.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                      onTapOutside: (_) => FocusScope.of(context).unfocus(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: _softTealSurface,
                        borderRadius: AppRadius.rMd,
                        border: Border.all(
                          color: AppColors.accentContainer,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Strong Password Tips',
                            style: AppTypography.labelLg.copyWith(
                              color: AppColors.onAccentContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '• At least 8 characters\n'
                            '• Combination of uppercase and lowercase letters\n'
                            '• Contains numbers and symbols\n'
                            '• Do not use personal information',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _buildStickyBar(),
        ],
      ),
    );
  }

  Widget _buildStickyBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: AppColors.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        child: AppButton(
          label: _isLoading ? 'Changing...' : 'Change Password',
          onPressed: _changePassword,
          isLoading: _isLoading,
          isExpanded: true,
          height: AppSpacing.buttonMinHeight,
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _BackButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Back',
      child: SizedBox(
        width: 44,
        height: 44,
        child: Material(
          color: AppColors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.rMd,
            side: const BorderSide(color: AppColors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            borderRadius: AppRadius.rMd,
            child: const Center(
              child: Icon(
                Icons.arrow_back_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

