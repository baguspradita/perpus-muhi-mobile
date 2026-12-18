import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import 'app_badge.dart';
import 'book_cover_thumbnail.dart';

class BookCard extends StatefulWidget {
  final String title;
  final String author;
  final String? coverUrl;
  final Color coverColor;
  final bool isAvailable;
  final String? loanStatus;
  final String? dueDate;
  final VoidCallback? onTap;
  final bool isGridMode;
  final String? heroTag;
  final int bookId;
  final String? badgeLabel;

  const BookCard({
    super.key,
    required this.title,
    required this.author,
    this.coverUrl,
    this.coverColor = AppColors.primary,
    this.isAvailable = true,
    this.loanStatus,
    this.dueDate,
    this.onTap,
    this.isGridMode = false,
    this.heroTag,
    this.bookId = 0,
    this.badgeLabel,
  });

  @override
  State<BookCard> createState() => _BookCardState();
}

class _BookCardState extends State<BookCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return widget.isGridMode ? _buildGridCard() : _buildDetailCard();
  }

  Widget _buildGridCard() {
    return Semantics(
      button: widget.onTap != null,
      label: widget.title,
      child: Material(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.card,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: widget.onTap != null
              ? (highlighted) => setState(() => _isPressed = highlighted)
              : null,
          child: AnimatedScale(
            scale: _isPressed ? AppMotion.pressScale : 1.0,
            duration: AppMotion.fast,
            child: Ink(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: AppRadius.card,
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                      child: Hero(
                        tag: widget.heroTag ?? 'book_cover_${widget.bookId}',
                        child: BookCoverThumbnail(
                          coverUrl: widget.coverUrl,
                          width: double.infinity,
                          height: double.infinity,
                          borderRadius: AppRadius.rMd,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleMd.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.onSurface,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Flexible(child: _buildStatusBadge()),
                            if (widget.badgeLabel != null &&
                                widget.badgeLabel!.isNotEmpty) ...[
                              const SizedBox(width: 4),
                              AppBadge(
                                text: widget.badgeLabel!,
                                variant: AppBadgeVariant.info,
                                fontSize: 10,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ),
    ),
    ),
    );
  }

  Widget _buildDetailCard() {
    return Semantics(
      button: widget.onTap != null,
      label: widget.title,
      child: Material(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.card,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: widget.onTap != null
              ? (highlighted) => setState(() => _isPressed = highlighted)
              : null,
          child: AnimatedScale(
            scale: _isPressed ? AppMotion.pressScale : 1.0,
            duration: AppMotion.fast,
            child: Ink(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: AppRadius.card,
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: Hero(
                      tag: widget.heroTag ?? 'book_cover_${widget.bookId}',
                      child: BookCoverThumbnail(
                        coverUrl: widget.coverUrl,
                        width: double.infinity,
                        height: 140,
                        iconSize: 36,
                        borderRadius: AppRadius.rMd,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleMd.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (widget.dueDate != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Due: ${widget.dueDate}',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildStatusBadge(),
                            const Icon(
                              Icons.arrow_forward_ios,
                              size: 12,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ),
    ),
    ),
    );
  }

  Widget _buildStatusBadge() {
    String text;
    AppBadgeVariant variant;

    if (widget.loanStatus == 'Dipinjam Saya' || widget.loanStatus == 'Borrowed by Me') {
      text = 'Borrowed by Me';
      variant = AppBadgeVariant.info;
    } else if (widget.loanStatus != null) {
      text = widget.loanStatus!;
      variant = AppBadgeVariant.warning;
    } else if (widget.isAvailable) {
      text = 'Available';
      variant = AppBadgeVariant.success;
    } else {
      text = 'Borrowed';
      variant = AppBadgeVariant.warning;
    }

    return AppBadge(
      text: text,
      variant: variant,
      fontSize: 11,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    );
  }
}