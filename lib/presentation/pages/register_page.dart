import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dependency_injection/injection_container.dart';
import '../../core/routes/route_names.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_effects.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/validators.dart';
import '../providers/auth_provider.dart';
import '../widgets/app_button.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmController = TextEditingController();
  final _noTelpController = TextEditingController();
  final _alamatController = TextEditingController();
  final _nisnController = TextEditingController();
  final _nipController = TextEditingController();
  final _mapelController = TextEditingController();

  String _selectedRole = 'siswa';
  bool _isPasswordHidden = true;
  bool _isPasswordConfirmHidden = true;
  int? _selectedJurusanId;
  String? _selectedKelas;

  List<Map<String, dynamic>> _jurusanList = [];
  bool _isLoadingJurusan = false;

  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 30), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: const Interval(0.2, 0.8, curve: Curves.easeOutCubic),
          ),
        );
    _animationController.forward();
    _loadJurusan();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _namaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    _noTelpController.dispose();
    _alamatController.dispose();
    _nisnController.dispose();
    _nipController.dispose();
    _mapelController.dispose();
    super.dispose();
  }

  Future<void> _loadJurusan() async {
    setState(() => _isLoadingJurusan = true);
    try {
      final dio = sl<Dio>();
      final response = await dio.get('/jurusan/aktif');
      if (!mounted) return;
      final data = response.data;
      if (data is Map<String, dynamic> && data['data'] != null) {
        final list = data['data'] as List;
        setState(() {
          _jurusanList = list.map((e) => e as Map<String, dynamic>).toList();
          _isLoadingJurusan = false;
        });
      } else {
        setState(() => _isLoadingJurusan = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingJurusan = false);
    }
  }

  Future<void> _register() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    await ref
        .read(authNotifierProvider.notifier)
        .register(
          nama: _namaController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          passwordConfirmation: _passwordConfirmController.text,
          noTelp: _noTelpController.text.trim(),
          alamat: _alamatController.text.trim(),
          role: _selectedRole,
          nisn: _selectedRole == 'siswa' ? _nisnController.text.trim() : null,
          jurusanId: _selectedRole == 'siswa'
              ? _selectedJurusanId?.toString()
              : null,
          kelas: _selectedRole == 'siswa' ? _selectedKelas : null,
          nip: _selectedRole == 'guru' ? _nipController.text.trim() : null,
          mapel: _selectedRole == 'guru' ? _mapelController.text.trim() : null,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);

    ref.listen(authNotifierProvider, (previous, next) {
      if (next.isAuthenticated) {
        context.go(RouteNames.home);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            // Ambient gradient backdrop
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppGradients.heroCenterRadial(
                      primaryColor: AppColors.primary.withValues(alpha: 0.03),
                      accentColor: AppColors.accent.withValues(alpha: 0.03),
                      radius: 0.9,
                    ),
                  ),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                        vertical: AppSpacing.xl,
                      ),
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 480),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    _buildBackButton(context),
                                    const SizedBox(height: AppSpacing.md),
                                    _buildHeader(),
                                    const SizedBox(height: AppSpacing.xxl),
                                    _buildRoleSelector(),
                                    const SizedBox(height: AppSpacing.xl),
                                    _buildFormFields(),
                                    if (authState.errorMessage.isNotEmpty) ...[
                                      const SizedBox(height: AppSpacing.lg),
                                      _buildErrorMessage(authState.errorMessage),
                                    ],
                                    const SizedBox(height: AppSpacing.xxl),
                                    AppButton(
                                      label: 'Create Account',
                                      isExpanded: true,
                                      isLoading: authState.isLoading,
                                      height: AppSpacing.buttonMinHeight,
                                      icon: Icons.person_add_alt_1_rounded,
                                      onPressed: _register,
                                    ),
                                    const SizedBox(height: AppSpacing.xl),
                                    _buildFooter(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: 44,
        height: 44,
        child: IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.login);
            }
          },
          tooltip: 'Back to Sign In',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surfaceContainerLowest,
            foregroundColor: AppColors.onSurface,
            side: const BorderSide(color: AppColors.outlineVariant),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
          ),
          icon: const Icon(Icons.arrow_back_rounded, size: 20),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        // Logo asset in rounded card
        Container(
          width: 100,
          height: 100,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: AppRadius.rXl,
            border: Border.all(color: AppColors.outlineVariant),
            boxShadow: AppGradients.elevation2,
          ),
          child: Image.asset(
            'assets/images/logo-muhi.png',
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Create Account',
          style: AppTypography.headlineLg.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: AppColors.onSurface,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Join Muhi Library to access our rich collection of books',
          style: AppTypography.bodyLg.copyWith(
            color: AppColors.onSurfaceVariant,
            height: 1.6,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildRoleSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'I am a',
          style: AppTypography.label.copyWith(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: AppRadius.rMd,
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Row(
            children: [
              Expanded(
                child: _RoleChip(
                  label: 'Student',
                  icon: Icons.school_rounded,
                  isSelected: _selectedRole == 'siswa',
                  onTap: () => setState(() => _selectedRole = 'siswa'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _RoleChip(
                  label: 'Teacher',
                  icon: Icons.person,
                  isSelected: _selectedRole == 'guru',
                  onTap: () => setState(() => _selectedRole = 'guru'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  InputDecoration _buildInputDecoration({
    required String labelText,
    String? hintText,
    required Widget prefixIcon,
    Widget? suffixIcon,
    bool enabled = true,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: enabled
          ? AppColors.surfaceContainerLowest
          : AppColors.surfaceContainerLow,
      constraints: const BoxConstraints(minHeight: AppSpacing.buttonMinHeight),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.inputPaddingHorizontal,
        vertical: AppSpacing.inputPaddingVertical,
      ),
      labelStyle: AppTypography.labelMd.copyWith(
        color: AppColors.onSurfaceVariant,
      ),
      floatingLabelStyle: AppTypography.labelMd.copyWith(
        color: AppColors.primary,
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
      disabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.input,
        borderSide: const BorderSide(color: AppColors.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.input,
        borderSide: const BorderSide(color: AppColors.focusRing, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppRadius.input,
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: AppRadius.input,
        borderSide: const BorderSide(color: AppColors.danger, width: 2),
      ),
      alignLabelWithHint: true,
    );
  }

  Widget _buildPasswordVisibilityButton({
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

  Widget _buildFormFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _namaController,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
          decoration: _buildInputDecoration(
            labelText: 'Full Name',
            hintText: 'Enter your full name',
            prefixIcon: const Icon(Icons.person_outline, size: 20),
          ),
          validator: (v) => Validators.required(v, fieldName: 'Full Name'),
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
          decoration: _buildInputDecoration(
            labelText: 'Email',
            hintText: 'example@email.com',
            prefixIcon: const Icon(Icons.email_outlined, size: 20),
          ),
          validator: Validators.email,
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          controller: _passwordController,
          obscureText: _isPasswordHidden,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
          style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
          decoration: _buildInputDecoration(
            labelText: 'Password',
            hintText: 'Minimum 8 characters',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
            suffixIcon: _buildPasswordVisibilityButton(
              isHidden: _isPasswordHidden,
              onPressed: () =>
                  setState(() => _isPasswordHidden = !_isPasswordHidden),
            ),
          ),
          validator: Validators.password,
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          controller: _passwordConfirmController,
          obscureText: _isPasswordConfirmHidden,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
          style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
          decoration: _buildInputDecoration(
            labelText: 'Confirm Password',
            hintText: 'Repeat password',
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
            suffixIcon: _buildPasswordVisibilityButton(
              isHidden: _isPasswordConfirmHidden,
              onPressed: () => setState(
                () => _isPasswordConfirmHidden = !_isPasswordConfirmHidden,
              ),
            ),
          ),
          validator: (v) =>
              Validators.confirmPassword(v, _passwordController.text),
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          controller: _noTelpController,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.telephoneNumber],
          style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
          decoration: _buildInputDecoration(
            labelText: 'Phone Number',
            hintText: '0812xxxxxxx',
            prefixIcon: const Icon(Icons.phone_outlined, size: 20),
          ),
          validator: Validators.phone,
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          controller: _alamatController,
          maxLines: 2,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.streetAddressLine1],
          style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
          decoration: _buildInputDecoration(
            labelText: 'Address',
            hintText: 'Enter your full address',
            prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
          ),
          validator: (v) => Validators.required(v, fieldName: 'Address'),
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
        ),
        if (_selectedRole == 'siswa') ...[
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _nisnController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
            decoration: _buildInputDecoration(
              labelText: 'Student ID (NISN)',
              hintText: 'Enter Student ID (NISN)',
              prefixIcon: const Icon(Icons.badge_outlined, size: 20),
            ),
            validator: (v) =>
                Validators.numeric(v, fieldName: 'Student ID (NISN)'),
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_isLoadingJurusan)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else if (_jurusanList.isEmpty)
            TextFormField(
              enabled: false,
              decoration: _buildInputDecoration(
                labelText: 'Major',
                hintText: 'No major data',
                prefixIcon: const Icon(Icons.school_rounded, size: 20),
                enabled: false,
              ),
            )
          else
            DropdownButtonFormField<int>(
              initialValue: _selectedJurusanId,
              isExpanded: true,
              dropdownColor: AppColors.surfaceContainerLowest,
              hint: const Text('Select a major'),
              decoration: _buildInputDecoration(
                labelText: 'Major',
                prefixIcon: const Icon(Icons.school_rounded, size: 20),
              ),
              items: _jurusanList
                  .map(
                    (j) => DropdownMenuItem<int>(
                      value: j['id'] as int?,
                      child: Text(
                        j['nama_jurusan'] as String? ?? '',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedJurusanId = v),
              validator: (v) => v == null ? 'Please select a major' : null,
            ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: _selectedKelas,
            isExpanded: true,
            dropdownColor: AppColors.surfaceContainerLowest,
            hint: const Text('Select a grade'),
            decoration: _buildInputDecoration(
              labelText: 'Grade',
              prefixIcon: const Icon(Icons.class_outlined, size: 20),
            ),
            items: const [
              DropdownMenuItem(value: '10', child: Text('Grade 10')),
              DropdownMenuItem(value: '11', child: Text('Grade 11')),
              DropdownMenuItem(value: '12', child: Text('Grade 12')),
            ],
            onChanged: (v) => setState(() => _selectedKelas = v),
            validator: (v) => v == null ? 'Please select a grade' : null,
          ),
        ],
        if (_selectedRole == 'guru') ...[
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _nipController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
            decoration: _buildInputDecoration(
              labelText: 'Employee ID (NIP)',
              hintText: 'Enter Employee ID (NIP)',
              prefixIcon: const Icon(Icons.badge_outlined, size: 20),
            ),
            validator: (v) =>
                Validators.numeric(v, fieldName: 'Employee ID (NIP)'),
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _mapelController,
            textInputAction: TextInputAction.done,
            style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
            decoration: _buildInputDecoration(
              labelText: 'Subject',
              hintText: 'Enter subject (optional)',
              prefixIcon: const Icon(Icons.menu_book_outlined, size: 20),
            ),
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
          ),
        ],
      ],
    );
  }

  Widget _buildErrorMessage(String message) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.dangerContainer,
        borderRadius: AppRadius.rMd,
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline,
              color: AppColors.danger,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodyMedium.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'Already have an account? ',
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
        TextButton(
          onPressed: () => context.go(RouteNames.login),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            minimumSize: const Size(44, 44),
          ),
          child: Text(
            'Sign In',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.accentText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _RoleChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.rMd,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.transparent,
              borderRadius: AppRadius.rMd,
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: isSelected
                      ? AppColors.onPrimary
                      : AppColors.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  label,
                  style: AppTypography.bodyMedium.copyWith(
                    color: isSelected
                        ? AppColors.onPrimary
                        : AppColors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
