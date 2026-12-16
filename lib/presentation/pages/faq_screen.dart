import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Help & FAQ'),
        centerTitle: true,
        automaticallyImplyLeading: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const SizedBox(height: AppSpacing.sm),
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.primaryFixed,
              borderRadius: AppRadius.rLg,
            ),
            child: Column(
              children: [
                Icon(
                  Icons.help_outline,
                  size: 48,
                  color: AppColors.primary,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'How can we help you?',
                  style: AppTypography.headlineMd.copyWith(
                    color: AppColors.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Peminjaman Section
          _buildSectionTitle('BOOK LOANS'),
          const SizedBox(height: AppSpacing.sm),
          _buildExpandableTile(
            'How do I borrow a book?',
            'Go to the Catalog menu, find your desired book, then tap the "Borrow" button on the book details. Make sure the book is available before borrowing.',
          ),
          _buildExpandableTile(
            'What is the maximum loan limit?',
            'Each student can borrow up to 3 books at the same time for a period of 7 days.',
          ),
          _buildExpandableTile(
            'How do I return a book?',
            'Bring the book directly to the library desk before the due date. Library staff will record the return in the system.',
          ),

          const SizedBox(height: AppSpacing.lg),

          // Denda Section
          _buildSectionTitle('FINES'),
          const SizedBox(height: AppSpacing.sm),
          _buildExpandableTile(
            'Are there late return fines?',
            'Yes, a fine of Rp 1,000/day will apply if books are returned past the due date. Contact staff for fine payment details.',
          ),
          _buildExpandableTile(
            'How do I pay fines?',
            'Contact library staff to pay fines. Payments can be made in cash at the library.',
          ),

          const SizedBox(height: AppSpacing.lg),

          // Akun Section
          _buildSectionTitle('ACCOUNT & PROFILE'),
          const SizedBox(height: AppSpacing.sm),
          _buildExpandableTile(
            'How do I change my password?',
            'Go to the Profile menu, select "Change Password", enter your current password and new password, then tap save.',
          ),
          _buildExpandableTile(
            'My data is incorrect, how do I change it?',
            'Go to the Profile menu, select "Edit Profile", update the necessary details, then tap "Save Changes".',
          ),
          _buildExpandableTile(
            'Forgot password, how do I reset it?',
            'Contact library staff or the school admin to reset your account password.',
          ),

          const SizedBox(height: AppSpacing.lg),

          // Hubungi Section
          _buildSectionTitle('CONTACT US'),
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: AppRadius.rLg,
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildContactItem(
                  Icons.email_outlined,
                  'Email',
                  'perpustakaan@smkmuhi.sch.id',
                ),
                const SizedBox(height: AppSpacing.md),
                _buildContactItem(
                  Icons.phone_outlined,
                  'Phone',
                  '(021) 1234-5678',
                ),
                const SizedBox(height: AppSpacing.md),
                _buildContactItem(
                  Icons.location_on_outlined,
                  'Address',
                  'Jl. Pendidikan No. 1, Jakarta Selatan',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTypography.labelMd.copyWith(
        color: AppColors.primary,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildExpandableTile(String question, String answer) {
    return _ExpandableTile(question: question, answer: answer);
  }

  Widget _buildContactItem(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primaryFixed,
            borderRadius: AppRadius.rMd,
          ),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.outline,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                value,
                style: AppTypography.bodyLg.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExpandableTile extends StatefulWidget {
  final String question;
  final String answer;

  const _ExpandableTile({required this.question, required this.answer});

  @override
  State<_ExpandableTile> createState() => _ExpandableTileState();
}

class _ExpandableTileState extends State<_ExpandableTile> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.rMd,
        border: Border.all(
          color: _isExpanded ? AppColors.primary : AppColors.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: AppRadius.rMd,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.question,
                      style: AppTypography.bodyLg.copyWith(
                        fontWeight: FontWeight.w500,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: AppColors.outline,
                  ),
                ],
              ),
            ),
          ),
          if (_isExpanded)
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: AppSpacing.md,
              ),
              child: Text(
                widget.answer,
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
        ],
      ),
    );
  }
}