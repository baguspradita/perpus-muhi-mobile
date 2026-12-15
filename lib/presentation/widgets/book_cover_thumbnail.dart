import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';

/// Uniform Option 3 book cover thumbnail container.
/// Uses #F1F5F9 surface, 1px #E2E8F0 border, and #1E3A5F book icon fallback.
class BookCoverThumbnail extends StatelessWidget {
  final String? coverUrl;
  final double? width;
  final double? height;
  final double iconSize;
  final BorderRadius? borderRadius;

  const BookCoverThumbnail({
    super.key,
    this.coverUrl,
    this.width,
    this.height,
    this.iconSize = 32,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = borderRadius ?? AppRadius.rMd;
    final hasCover = coverUrl != null && coverUrl!.trim().isNotEmpty;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: effectiveRadius,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasCover
          ? CachedNetworkImage(
              imageUrl: coverUrl!,
              fit: BoxFit.cover,
              width: width ?? double.infinity,
              height: height ?? double.infinity,
              placeholder: (context, url) => _buildIconPlaceholder(),
              errorWidget: (context, url, error) => _buildIconPlaceholder(),
            )
          : _buildIconPlaceholder(),
    );
  }

  Widget _buildIconPlaceholder() {
    return Center(
      child: Icon(
        Icons.menu_book_rounded,
        size: iconSize,
        color: AppColors.primary,
      ),
    );
  }
}