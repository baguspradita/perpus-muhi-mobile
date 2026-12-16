import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/category_label_utils.dart';

class CategoryChip extends StatefulWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const CategoryChip({
    super.key,
    required this.label,
    this.isSelected = false,
    required this.onTap,
  });

  @override
  State<CategoryChip> createState() => _CategoryChipState();
}

class _CategoryChipState extends State<CategoryChip> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: widget.label,
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.badge,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (highlighted) =>
              setState(() => _isPressed = highlighted),
          borderRadius: AppRadius.badge,
          child: AnimatedScale(
            scale: _isPressed ? AppMotion.pressScale : 1.0,
            duration: AppMotion.fast,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              constraints: const BoxConstraints(minHeight: 44),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: widget.isSelected
                    ? AppColors.primary
                    : AppColors.surfaceContainerLowest,
                borderRadius: AppRadius.badge,
                border: Border.all(
                  color: widget.isSelected
                      ? AppColors.primary
                      : AppColors.outlineVariant,
                ),
              ),
              child: Text(
                widget.label,
                style: AppTypography.labelMd.copyWith(
                  color: widget.isSelected
                      ? AppColors.onPrimary
                      : AppColors.onSurface,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CategoryChipsScroll extends StatelessWidget {
  final List<CategoryItem> categories;
  final int selectedIndex;
  final ValueChanged<int> onCategorySelected;

  const CategoryChipsScroll({
    super.key,
    required this.categories,
    required this.selectedIndex,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        key: const PageStorageKey('category_chips_scroll'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final category = categories[index];
          return CategoryChip(
            label: category.label,
            isSelected: index == selectedIndex,
            onTap: () => onCategorySelected(index),
          );
        },
      ),
    );
  }
}

class CategoryItem {
  final String label;
  final int? id;

  const CategoryItem({required this.label, this.id});

  static List<CategoryItem> staticCategories() {
    return const [
      CategoryItem(label: 'All'),
      CategoryItem(label: 'Science'),
      CategoryItem(label: 'Fiction'),
      CategoryItem(label: 'History'),
    ];
  }

  static List<CategoryItem> fromApiData(List<dynamic> apiList) {
    return apiList.map((item) {
      final rawName =
          item['nama_kategori'] as String? ??
          item['nama_subjek'] as String?;
      return CategoryItem(
        id: item['id'] as int?,
        label: CategoryLabelUtils.toEnglishLabel(rawName),
      );
    }).toList();
  }
}