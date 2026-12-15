import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/route_names.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_effects.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entities/user_entity.dart';
import '../providers/auth_provider.dart';
import '../widgets/user_avatar.dart';

class IdentificationScreen extends ConsumerWidget {
  const IdentificationScreen({super.key});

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;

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
        title: const Text('Member Card'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDigitalMemberCard(user),
            const SizedBox(height: AppSpacing.lg),
            _buildMemberInformationCard(user),
          ],
        ),
      ),
      bottomNavigationBar: Container(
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
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push(RouteNames.editProfile),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Edit Profile'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary, width: 1.5),
                minimumSize: const Size.fromHeight(AppSpacing.buttonMinHeight),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
                textStyle: AppTypography.buttonMd.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDigitalMemberCard(UserEntity? user) {
    final displayName =
        (user?.nama != null && user!.nama.trim().isNotEmpty)
            ? user.nama.trim()
            : 'Library Member';
    final idLabel = _resolveIdLabel(user);
    final idValue = _resolveIdValue(user);
    final roleSubtitle = _resolveRoleSubtitle(user);

    return ClipRRect(
      borderRadius: AppRadius.card,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: AppRadius.card,
        ),
        child: NoiseOverlay(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      'MUHI LIBRARY MEMBER CARD',
                      style: AppTypography.labelMd.copyWith(
                        color: AppColors.accentLight,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentLight.withValues(alpha: 0.14),
                        borderRadius: AppRadius.badge,
                        border: Border.all(
                          color: AppColors.accentLight.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.accentLight,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Active Member',
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.accentLight,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    UserAvatar(
                      name: displayName,
                      size: 56,
                      backgroundColor: AppColors.accent.withValues(alpha: 0.4),
                      textColor: AppColors.accentLight,
                      showBorder: true,
                      borderColor:
                          AppColors.accentLight.withValues(alpha: 0.45),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: AppTypography.headlineMd.copyWith(
                              color: AppColors.onPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            roleSubtitle,
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.inputBorder,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Divider(
                  height: 1,
                  thickness: 1,
                  color: Colors.white.withValues(alpha: 0.16),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  idLabel,
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.inputBorder,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  idValue,
                  style: AppTypography.dataLg.copyWith(
                    color: AppColors.accentLight,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMemberInformationCard(UserEntity? user) {
    final email =
        (user?.email.trim().isNotEmpty == true) ? user!.email.trim() : '-';
    final phone =
        (user?.noTelp?.trim().isNotEmpty == true) ? user!.noTelp!.trim() : '-';
    final address =
        (user?.alamat?.trim().isNotEmpty == true) ? user!.alamat!.trim() : '-';
    final (academicLabel, academicValue) = _resolveAcademicField(user);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Member Information',
          style: AppTypography.titleLg.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: AppRadius.card,
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Column(
            children: [
              _InfoRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: email,
              ),
              const _InfoDivider(),
              _InfoRow(
                icon: Icons.phone_outlined,
                label: 'Phone Number',
                value: phone,
              ),
              const _InfoDivider(),
              _InfoRow(
                icon: Icons.school_outlined,
                label: academicLabel,
                value: academicValue,
              ),
              const _InfoDivider(),
              _InfoRow(
                icon: Icons.location_on_outlined,
                label: 'Address',
                value: address,
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _resolveIdLabel(UserEntity? user) {
    if (user?.nisn != null && user!.nisn!.trim().isNotEmpty) {
      return 'STUDENT ID (NISN)';
    }
    if (user?.nip != null && user!.nip!.trim().isNotEmpty) {
      return 'EMPLOYEE ID (NIP)';
    }
    return user?.role == 'guru' ? 'EMPLOYEE ID (NIP)' : 'MEMBER ID';
  }

  String _resolveIdValue(UserEntity? user) {
    if (user?.nisn != null && user!.nisn!.trim().isNotEmpty) {
      return user.nisn!.trim();
    }
    if (user?.nip != null && user!.nip!.trim().isNotEmpty) {
      return user.nip!.trim();
    }
    if (user != null) {
      return 'ID-${user.id}';
    }
    return '-';
  }

  String _resolveRoleSubtitle(UserEntity? user) {
    final roleName = switch (user?.role) {
      'siswa' => 'Student',
      'guru' => 'Teacher',
      'petugas' => 'Staff',
      _ => 'Member',
    };
    if (user?.role == 'siswa' && user?.kelas != null && user!.kelas! > 0) {
      return '$roleName · Grade ${user.kelas}';
    }
    return roleName;
  }

  (String, String) _resolveAcademicField(UserEntity? user) {
    if (user?.role == 'guru') {
      final subject = user?.mapel?.trim() ?? '';
      return ('Subject', subject.isNotEmpty ? subject : '-');
    }
    final major = user?.jurusan?.trim() ?? '';
    if (major.isNotEmpty) {
      return ('Major', major);
    }
    final subject = user?.mapel?.trim() ?? '';
    if (subject.isNotEmpty) {
      return ('Subject', subject);
    }
    return ('Major', '-');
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

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoDivider extends StatelessWidget {
  const _InfoDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 48),
      child: Divider(
        height: 1,
        thickness: 1,
        color: AppColors.outlineVariant,
      ),
    );
  }
}
