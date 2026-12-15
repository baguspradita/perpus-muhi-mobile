import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('About Application'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.xl),
            // Brand illustration + App Name
            Center(
              child: Container(
                width: 112,
                height: 112,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: AppRadius.rXl,
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Image.asset(
                  'assets/images/logo-muhi.png',
                  fit: BoxFit.contain,
                  semanticLabel: 'Muhi Library Logo',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Muhi Library',
              style: AppTypography.headlineLg,
            ),
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: AppColors.accentContainer,
                borderRadius: AppRadius.badge,
              ),
              child: Text(
                'Version 1.0.0',
                style: AppTypography.labelSm.copyWith(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Deskripsi
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'About',
                    style: AppTypography.headlineMd,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Muhi Library is a mobile application for the '
                    'library management system at SMK Muhi. '
                    'This app enables students and teachers to '
                    'borrow, return, and manage books '
                    'digitally.',
                    style: AppTypography.bodyLg.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Fitur
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Key Features',
                    style: AppTypography.headlineMd,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _buildFeatureItem(
                    Icons.search_rounded,
                    'Book Catalog',
                    'Search and explore the library book collection',
                  ),
                  _buildFeatureItem(
                    Icons.menu_book,
                    'Loans',
                    'Borrow books online and manage records',
                  ),
                  _buildFeatureItem(
                    Icons.history_outlined,
                    'History',
                    'View borrowing and return history',
                  ),
                  _buildFeatureItem(
                    Icons.person,
                    'Profile',
                    'Manage your profile data and identity',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Developer
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Developer',
                    style: AppTypography.headlineMd,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _buildInfoRow('Developed by', 'SMK Muhi IT Team'),
                  _buildInfoRow('Platform', 'Flutter (Cross-platform)'),
                  _buildInfoRow('Backend', 'Laravel REST API'),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Legal links
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Legal',
                    style: AppTypography.headlineMd,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _buildLegalRow(
                    context,
                    Icons.policy_outlined,
                    'Privacy Policy',
                    'Muhi Library collects only your registered school identity (name, school email, NISN or NIP, and phone number) to manage book borrowing, return tracking, and overdue reminders. Account data is kept strictly for SMK Muhammadiyah 1 Yogyakarta library administration.',
                  ),
                  const Divider(height: AppSpacing.lg, thickness: 1),
                  _buildLegalRow(
                    context,
                    Icons.description_outlined,
                    'Terms & Conditions',
                    'Members may borrow up to 3 active books for a maximum of 7 days per transaction. Late returns incur a fine of Rp 1,000 per day. Please keep borrowed books in good condition and return them on time at the library counter.',
                  ),
                  const Divider(height: AppSpacing.lg, thickness: 1),
                  _buildLegalRow(
                    context,
                    Icons.contact_support_outlined,
                    'Contact Us',
                    'SMK Muhammadiyah 1 Yogyakarta Library\nAvailable during school hours (Monday to Friday, 07:00 - 15:00 WIB). Please visit the library desk for account activation, loan extensions, or book availability inquiries.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Copyright
            Text(
              '© 2025 SMK Muhi. All Rights Reserved.',
              style: AppTypography.bodySm.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }

  Widget _buildLegalRow(
    BuildContext context,
    IconData icon,
    String title,
    String dialogBody,
  ) {
    return InkWell(
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title, style: AppTypography.headlineMd),
            content: SingleChildScrollView(
              child: Text(
                dialogBody,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(44, 44),
                ),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      },
      borderRadius: AppRadius.rMd,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.accentContainer,
                  borderRadius: AppRadius.rMd,
                ),
                child: Icon(icon, color: AppColors.accentText, size: 18),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.bodyLg.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: AppColors.textMuted,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.rLg,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: child,
    );
  }

  Widget _buildFeatureItem(IconData icon, String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryFixed,
              borderRadius: AppRadius.rMd,
            ),
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyLg.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  description,
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.outline,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodySm.copyWith(
              color: AppColors.outline,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodySm.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}