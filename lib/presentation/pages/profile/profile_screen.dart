import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routes/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/entities/user_entity.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/peminjaman_provider.dart';
import '../../widgets/spring_sheet.dart';
import '../../widgets/user_avatar.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const Color _softTealSurface = Color(0xFFF0FDFA);
  static const Color _signOutBackground = AppColors.dangerContainer;
  static const Color _signOutBorder = Color(0xFFFECACA);
  static const Color _signOutForeground = AppColors.danger;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text('Profile'),
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: AppColors.primary),
            tooltip: 'Account Settings',
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () => _showSettingsOptions(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileSummaryCard(user),
            const SizedBox(height: AppSpacing.lg),
            _buildMenuListSection(context),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSummaryCard(UserEntity? user) {
    final peminjamanState = ref.watch(peminjamanProvider);
    final activeLoansCount = peminjamanState.peminjamanAktif.length;
    final returnedLoansCount = peminjamanState.peminjamanRiwayat.length;

    final displayName =
        (user?.nama != null && user!.nama.trim().isNotEmpty)
            ? user.nama.trim()
            : 'Library Member';
    final roleLabel = _roleLabel(user?.role);
    final idInfo = _resolveMemberIdLabel(user);
    final academicDetail = _resolveAcademicDetail(user);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UserAvatar(
                  name: displayName,
                  size: 68,
                  backgroundColor: AppColors.primary,
                  textColor: AppColors.accentLight,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: AppTypography.headlineMd.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _softTealSurface,
                          borderRadius: AppRadius.badge,
                          border: Border.all(
                            color: AppColors.accentContainer,
                          ),
                        ),
                        child: Text(
                          roleLabel,
                          style: AppTypography.labelMd.copyWith(
                            color: AppColors.accentText,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      if (idInfo != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            const Icon(
                              Icons.badge_outlined,
                              size: 15,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                idInfo,
                                style: AppTypography.dataXs.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (academicDetail != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.school_outlined,
                              size: 15,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                academicDetail,
                                style: AppTypography.bodySm.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColors.outlineVariant,
          ),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _buildStatTile(
                    value: '$activeLoansCount',
                    label: 'Active Loans',
                    valueColor: AppColors.primary,
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.outlineVariant,
                ),
                Expanded(
                  child: _buildStatTile(
                    value: '$returnedLoansCount',
                    label: 'Returned',
                    valueColor: AppColors.accentText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile({
    required String value,
    required String label,
    required Color valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: AppTypography.dataLg.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTypography.bodySm.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String? _resolveMemberIdLabel(UserEntity? user) {
    if (user == null) return null;
    if (user.nisn != null && user.nisn!.trim().isNotEmpty) {
      return 'NISN ${user.nisn!.trim()}';
    }
    if (user.nip != null && user.nip!.trim().isNotEmpty) {
      return 'NIP ${user.nip!.trim()}';
    }
    if (user.email.trim().isNotEmpty) {
      return user.email.trim();
    }
    return null;
  }

  String? _resolveAcademicDetail(UserEntity? user) {
    if (user == null) return null;
    if (user.role == 'siswa') {
      final parts = <String>[];
      if (user.kelas != null && user.kelas! > 0) {
        parts.add('Grade ${user.kelas}');
      }
      if (user.jurusan != null && user.jurusan!.trim().isNotEmpty) {
        parts.add(user.jurusan!.trim());
      }
      return parts.isEmpty ? null : parts.join(' · ');
    }
    if (user.mapel != null && user.mapel!.trim().isNotEmpty) {
      return user.mapel!.trim();
    }
    if (user.jurusan != null && user.jurusan!.trim().isNotEmpty) {
      return user.jurusan!.trim();
    }
    return null;
  }

  Widget _buildMenuListSection(BuildContext context) {
    final unreadBadge = ref.watch(notificationProvider).unreadBadge;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('ACCOUNT'),
        _buildMenuCard([
          _buildMenuRowItem(
            icon: Icons.badge_outlined,
            iconBgColor: _softTealSurface,
            iconColor: AppColors.accentText,
            title: 'Digital Member Card',
            onTap: () => context.push(RouteNames.identification),
          ),
          _buildMenuRowItem(
            icon: Icons.person_outline_rounded,
            iconBgColor: _softTealSurface,
            iconColor: AppColors.accentText,
            title: 'Edit Profile',
            onTap: () => context.push(RouteNames.editProfile),
          ),
          _buildMenuRowItem(
            icon: Icons.lock_outline_rounded,
            iconBgColor: _softTealSurface,
            iconColor: AppColors.accentText,
            title: 'Change Password',
            onTap: () => context.push(RouteNames.changePassword),
          ),
          _buildMenuRowItem(
            icon: Icons.notifications_outlined,
            iconBgColor: _softTealSurface,
            iconColor: AppColors.accentText,
            title: 'Notifications',
            onTap: () => context.push(RouteNames.notifications),
            showDivider: false,
            badgeCount: unreadBadge,
          ),
        ]),
        const SizedBox(height: AppSpacing.lg),
        _buildSectionHeader('INFORMATION'),
        _buildMenuCard([
          _buildMenuRowItem(
            icon: Icons.info_outline_rounded,
            iconBgColor: AppColors.surfaceContainerLow,
            iconColor: AppColors.primary,
            title: 'About Library',
            onTap: () => context.push(RouteNames.about),
          ),
          _buildMenuRowItem(
            icon: Icons.help_outline_rounded,
            iconBgColor: AppColors.surfaceContainerLow,
            iconColor: AppColors.primary,
            title: 'Help & FAQ',
            onTap: () => _showHelpBottomSheet(context),
            showDivider: false,
          ),
        ]),
        const SizedBox(height: AppSpacing.lg),
        _buildSignOutButton(context),
      ],
    );
  }

  Widget _buildSignOutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _confirmLogout(context, ref),
        icon: const Icon(
          Icons.logout_rounded,
          size: 20,
          color: _signOutForeground,
        ),
        label: Text(
          'Sign Out',
          style: AppTypography.buttonMd.copyWith(
            color: _signOutForeground,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: _signOutBackground,
          foregroundColor: _signOutForeground,
          minimumSize: const Size.fromHeight(AppSpacing.buttonMinHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 14,
          ),
          side: const BorderSide(color: _signOutBorder),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
      child: Text(
        title,
        style: AppTypography.labelMd.copyWith(
          color: AppColors.textMuted,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildMenuCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }

  Widget _buildMenuRowItem({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
    bool showDivider = true,
    int badgeCount = 0,
  }) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          decoration: showDivider
              ? const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: AppColors.outlineVariant,
                    ),
                  ),
                )
              : null,
          child: Row(
            children: [
              Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: AppRadius.rSm,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (badgeCount > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.danger,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                  child: Text(
                    badgeCount > 9 ? '9+' : '$badgeCount',
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.onDanger,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSettingsOptions(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SpringSheet(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: const BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: AppColors.outlineVariant),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: AppRadius.rPill,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Account Settings',
                  style: AppTypography.titleLg.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ListTile(
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: _signOutForeground,
                  ),
                  title: Text(
                    'Sign Out of Account',
                    style: AppTypography.bodyMedium.copyWith(
                      color: _signOutForeground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _confirmLogout(context, ref);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showHelpBottomSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => SpringSheet(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: const BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: AppColors.outlineVariant),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: AppRadius.rPill,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Help & FAQ', style: AppTypography.headlineMd),
                const SizedBox(height: AppSpacing.md),
                _buildFAQItem(
                  'How do I borrow a book?',
                  'Open the Catalog menu, choose the desired book, then tap the Borrow Book button.',
                ),
                _buildFAQItem(
                  'How do I return a book?',
                  'Bring the borrowed book to the library desk before the due date. Library staff will process the return and update your loan status.',
                ),
                _buildFAQItem(
                  'Are there overdue fines?',
                  'Yes, fines apply if the return deadline is exceeded. Contact library staff for more information.',
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(
                        AppSpacing.buttonMinHeight,
                      ),
                    ),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFAQItem(String question, String answer) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            style: AppTypography.bodyMd.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            answer,
            style: AppTypography.bodySm.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  String _roleLabel(String? role) {
    switch (role) {
      case 'siswa':
        return 'Student';
      case 'guru':
        return 'Teacher';
      case 'petugas':
        return 'Staff';
      default:
        return role != null && role.isNotEmpty ? role : 'Member';
    }
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: const BorderSide(color: AppColors.outlineVariant),
        ),
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out of your account?'),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: AppColors.onDanger,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: const Text('Sign Out'),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await ref.read(authNotifierProvider.notifier).logout();
      if (context.mounted) {
        context.go(RouteNames.login);
      }
    }
  }
}

