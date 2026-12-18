import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/routes/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/category_label_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/buku_entity.dart';
import '../../providers/associated_books_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/book_detail_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/peminjaman_provider.dart';
import '../../providers/related_books_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/book_card.dart';
import '../../widgets/book_cover_thumbnail.dart';
import '../../widgets/loading_shimmer.dart';
import '../../widgets/section_header.dart';

class BookDetailScreen extends ConsumerStatefulWidget {
  final BukuEntity? book;
  final int? bookId;

  const BookDetailScreen({super.key, this.book, this.bookId})
      : assert(book != null || bookId != null);

  @override
  ConsumerState<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends ConsumerState<BookDetailScreen> {
  bool _isDescriptionExpanded = false;
  static const int _descriptionMaxLines = 4;

  late final int _bookId = widget.book?.id ?? widget.bookId!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(bookDetailProvider(_bookId).notifier).loadBuku(_bookId);
    });
  }

  BukuEntity? _getCurrentBook(BookDetailState detail) {
    final detailBook = detail.book;
    if (detailBook != null && widget.book != null) {
      return detailBook.copyWith(
        stokTersedia: detailBook.stokTersedia ?? widget.book!.stokTersedia,
        totalSalinan: detailBook.totalSalinan ?? widget.book!.totalSalinan,
        kodeDdc: detailBook.kodeDdc ?? widget.book!.kodeDdc,
      );
    }
    return detailBook ?? widget.book;
  }

  BukuEntity get currentBook =>
      _getCurrentBook(ref.read(bookDetailProvider(_bookId))) ?? widget.book!;

  PreferredSizeWidget _buildDetailAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      leadingWidth: 68,
      leading: Center(
        child: _BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.katalog);
            }
          },
        ),
      ),
      title: const Text('Book Detail'),
      centerTitle: true,
    );
  }

  Widget _buildDetailSkeleton() {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: LoadingShimmer(
              width: 170,
              height: 230,
              borderRadius: AppRadius.lg,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const LoadingShimmer(
            width: 110,
            height: 24,
            borderRadius: AppRadius.sm,
          ),
          const SizedBox(height: AppSpacing.sm),
          const LoadingShimmer(
            width: double.infinity,
            height: 28,
            borderRadius: AppRadius.sm,
          ),
          const SizedBox(height: AppSpacing.xs),
          const LoadingShimmer(
            width: 180,
            height: 18,
            borderRadius: AppRadius.sm,
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: AppRadius.card,
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LoadingShimmer(width: 130, height: 16, borderRadius: AppRadius.sm),
                SizedBox(height: AppSpacing.sm),
                LoadingShimmer(
                  width: double.infinity,
                  height: 14,
                  borderRadius: AppRadius.sm,
                ),
                SizedBox(height: AppSpacing.xs),
                LoadingShimmer(
                  width: double.infinity,
                  height: 14,
                  borderRadius: AppRadius.sm,
                ),
                SizedBox(height: AppSpacing.xs),
                LoadingShimmer(width: 220, height: 14, borderRadius: AppRadius.sm),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(bookDetailProvider(_bookId));
    final book = _getCurrentBook(detail);

    if (book == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: _buildDetailAppBar(context),
        body: (!detail.isLoading && detail.errorMessage.isNotEmpty)
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 40,
                        color: AppColors.error,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        detail.errorMessage,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMedium
                            .copyWith(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Retry',
                        icon: Icons.refresh_rounded,
                        onPressed: () => ref
                            .read(bookDetailProvider(_bookId).notifier)
                            .loadBuku(_bookId),
                      ),
                    ],
                  ),
                ),
              )
            : _buildDetailSkeleton(),
        bottomNavigationBar: detail.isLoading
            ? Container(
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
                child: const SafeArea(
                  top: false,
                  child: LoadingShimmer(
                    width: double.infinity,
                    height: 48,
                  ),
                ),
              )
            : null,
      );
    }

    final isAvailable =
        (book.stokTersedia ?? book.jumlah) > 0 && book.status == 'aktif';
    final relatedState = ref.watch(relatedBooksProvider(_bookId));
    final associatedState = ref.watch(associatedBooksProvider(_bookId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildDetailAppBar(context),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (detail.errorMessage.isNotEmpty && detail.book == null)
                    _buildErrorBanner(detail.errorMessage),
                  _buildCoverShowcase(book),
                  const SizedBox(height: AppSpacing.md),
                  _buildCategoryLabel(book),
                  const SizedBox(height: AppSpacing.md),
                  _buildMetadataStrip(book, isAvailable),
                  const SizedBox(height: AppSpacing.lg),
                  if (book.deskripsi != null && book.deskripsi!.isNotEmpty)
                    _buildDescriptionSection(book),
                  _buildPublicationAndCopyInfo(book),
                  const SizedBox(height: AppSpacing.xl),
                  _buildRelatedSection(context, book, relatedState),
                  _buildAssociatedSection(context, book, associatedState),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          isAvailable ? _buildActionBar() : _buildUnavailableBar(),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: AppRadius.rMd,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Failed to load details: $message',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.onErrorContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: () => ref
                .read(bookDetailProvider(currentBook.id).notifier)
                .loadBuku(currentBook.id),
            child: const Text(
              'Try Again',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverShowcase(BukuEntity book) {
    final ddc = book.kodeDdc?.trim();
    final accentLabel = (ddc != null && ddc.isNotEmpty)
        ? 'DDC $ddc'
        : 'LIBRARY COLLECTION';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppRadius.card,
      ),
      child: Row(
        children: [
          Hero(
            tag: 'book_cover_${book.id}',
            child: BookCoverThumbnail(
              coverUrl: book.coverUrl,
              width: 96,
              height: 132,
              iconSize: 38,
              borderRadius: AppRadius.rMd,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  accentLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.accentLight,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 36,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.accentLight,
                    borderRadius: AppRadius.rXs,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  book.judul,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.headlineSm.copyWith(
                    color: AppColors.onPrimary,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  book.penulis.isNotEmpty ? book.penulis : 'Unknown Author',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.inputBorder,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryLabel(BukuEntity book) {
    final category = CategoryLabelUtils.toEnglishLabel(
      book.namaKategori,
      fallback: 'GENERAL COLLECTION',
    ).toUpperCase();
    return Text(
      category,
      style: AppTypography.labelMd.copyWith(
        color: AppColors.accentText,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildMetadataStrip(BukuEntity book, bool isAvailable) {
    final stockValue = isAvailable
        ? '${book.stokTersedia ?? book.jumlah} Available'
        : 'Borrowed';
    final shelfValue =
        (book.namaLokasi != null && book.namaLokasi!.trim().isNotEmpty)
            ? book.namaLokasi!.trim()
            : '-';
    final ddcValue = (book.kodeDdc != null && book.kodeDdc!.trim().isNotEmpty)
        ? book.kodeDdc!.trim()
        : '-';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.rMd,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _MetadataColumn(
                label: 'Stock',
                value: stockValue,
                valueStyle: AppTypography.titleMd.copyWith(
                  color: isAvailable ? AppColors.accentText : AppColors.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppColors.outlineVariant,
            ),
            Expanded(
              child: _MetadataColumn(
                label: 'Shelf',
                value: shelfValue,
                valueStyle: AppTypography.titleMd.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppColors.outlineVariant,
            ),
            Expanded(
              child: _MetadataColumn(
                label: 'DDC',
                value: ddcValue,
                valueStyle: AppTypography.dataSm.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDescriptionSection(BukuEntity book) {
    final description = book.deskripsi!;
    final isLong = _calculateLines(description) > _descriptionMaxLines;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Synopsis',
              style: AppTypography.titleLg.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            if (isLong)
              TextButton(
                onPressed: () => setState(
                  () => _isDescriptionExpanded = !_isDescriptionExpanded,
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.accentText,
                  minimumSize: const Size(44, 44),
                ),
                child: Text(
                  _isDescriptionExpanded ? 'Close' : 'Read more',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.accentText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          description,
          style: AppTypography.bodyMd.copyWith(
            color: AppColors.onSurfaceVariant,
            height: 1.6,
          ),
          maxLines: _isDescriptionExpanded ? null : _descriptionMaxLines,
          overflow:
              _isDescriptionExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  int _calculateLines(String text) {
    return (text.length / 38).ceil();
  }

  Widget _buildPublicationAndCopyInfo(BukuEntity book) {
    final publisher =
        book.penerbit.trim().isNotEmpty ? book.penerbit.trim() : '-';
    final year = book.tahunTerbit > 0 ? book.tahunTerbit.toString() : '-';

    final subject = book.namaSubjek?.trim();
    final ddc = book.kodeDdc?.trim();
    final String subjectDdc;
    if (subject != null && subject.isNotEmpty && ddc != null && ddc.isNotEmpty) {
      subjectDdc = '$subject (DDC $ddc)';
    } else if (subject != null && subject.isNotEmpty) {
      subjectDdc = subject;
    } else if (ddc != null && ddc.isNotEmpty) {
      subjectDdc = 'DDC $ddc';
    } else {
      subjectDdc = '-';
    }

    final nomorSalinan = book.nomorSalinan?.trim();
    final totalSalinan = book.totalSalinan;
    final String copyInfo;
    if (nomorSalinan != null &&
        nomorSalinan.isNotEmpty &&
        totalSalinan != null) {
      copyInfo = 'Copy #$nomorSalinan ($totalSalinan total)';
    } else if (totalSalinan != null) {
      copyInfo = '$totalSalinan ${totalSalinan == 1 ? 'copy' : 'copies'}';
    } else if (nomorSalinan != null && nomorSalinan.isNotEmpty) {
      copyInfo = 'Copy #$nomorSalinan';
    } else {
      copyInfo = '1 copy';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Publication & Copy Info',
          style: AppTypography.titleLg.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: AppRadius.rMd,
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Column(
            children: [
              _DetailRow(
                icon: Icons.business_outlined,
                label: 'Publisher',
                value: publisher,
              ),
              _DetailDivider(),
              _DetailRow(
                icon: Icons.calendar_today_outlined,
                label: 'Year',
                value: year,
              ),
              _DetailDivider(),
              _DetailRow(
                icon: Icons.subject_outlined,
                label: 'Subject / DDC',
                value: subjectDdc,
              ),
              _DetailDivider(),
              _DetailRow(
                icon: Icons.collections_bookmark_outlined,
                label: 'Copy / Salinan',
                value: copyInfo,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRelatedSection(
    BuildContext context,
    BukuEntity activeBook,
    RelatedBooksState relatedState,
  ) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.8);
    final relatedListHeight = 232.0 + (textScale - 1.0) * 68.0;

    if (relatedState.isLoading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Related Books',
            actionLabel: 'See all',
            onAction: () => context.go(RouteNames.katalog),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: relatedListHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 4,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (_, __) => SizedBox(
                width: 152,
                child: _buildRelatedSkeleton(),
              ),
            ),
          ),
        ],
      );
    }

    if (relatedState.errorMessage.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Related Books',
            actionLabel: 'Try Again',
            onAction: () => ref
                .read(relatedBooksProvider(activeBook.id).notifier)
                .loadRelatedBooks(activeBook.id),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: AppRadius.rMd,
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: Text(
              relatedState.errorMessage,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      );
    }

    final books = relatedState.books;
    if (books.isEmpty) {
      return const SizedBox.shrink();
    }

    return _buildRecommendationShelf(
      context: context,
      title: 'Related Books',
      books: books,
      listHeight: relatedListHeight,
      heroPrefix: 'related_book_cover_${activeBook.id}',
      badgeBuilder: (book) => book.matchPercentage,
    );
  }

  Widget _buildAssociatedSection(
    BuildContext context,
    BukuEntity activeBook,
    AssociatedBooksState associatedState,
  ) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.8);
    final listHeight = 232.0 + (textScale - 1.0) * 68.0;

    if (associatedState.isLoading) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Frequently Borrowed Together',
              actionLabel: 'See all',
              onAction: () => context.go(RouteNames.katalog),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: listHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 4,
                separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
                itemBuilder: (_, __) => SizedBox(
                  width: 152,
                  child: _buildRelatedSkeleton(),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (associatedState.errorMessage.isNotEmpty ||
        associatedState.books.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: _buildRecommendationShelf(
        context: context,
        title: 'Frequently Borrowed Together',
        books: associatedState.books,
        listHeight: listHeight,
        heroPrefix: 'assoc_book_cover_${activeBook.id}',
        badgeBuilder: (book) => book.confidencePct,
      ),
    );
  }

  Widget _buildRecommendationShelf({
    required BuildContext context,
    required String title,
    required List<BukuEntity> books,
    required double listHeight,
    required String heroPrefix,
    required String? Function(BukuEntity book) badgeBuilder,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: title,
          actionLabel: 'See all',
          onAction: () => context.go(RouteNames.katalog),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: listHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: books.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
            itemBuilder: (context, index) {
              final recBook = books[index];
              return SizedBox(
                width: 152,
                child: BookCard(
                  title: recBook.judul,
                  author: recBook.penulis,
                  coverUrl: recBook.coverUrl,
                  isAvailable: (recBook.stokTersedia ?? recBook.jumlah) > 0,
                  bookId: recBook.id,
                  isGridMode: true,
                  heroTag: '${heroPrefix}_${recBook.id}',
                  badgeLabel: badgeBuilder(recBook),
                  onTap: () => context.push(
                    '/katalog/${recBook.id}',
                    extra: recBook,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRelatedSkeleton() {
    return Container(
      width: 152,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.outlineVariant),
      ),
      padding: const EdgeInsets.all(10),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: LoadingShimmer(
              width: double.infinity,
            ),
          ),
          SizedBox(height: 10),
          LoadingShimmer(
            width: double.infinity,
            height: 14,
            borderRadius: AppRadius.sm,
          ),
          SizedBox(height: 6),
          LoadingShimmer(
            width: 80,
            height: 12,
            borderRadius: AppRadius.sm,
          ),
        ],
      ),
    );
  }

  Widget _buildActionBar() {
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
          label: 'Borrow Book',
          isExpanded: true,
          height: 50,
          icon: Icons.library_add_rounded,
          onPressed: () => _showBorrowDialog(context, ref),
        ),
      ),
    );
  }

  Widget _buildUnavailableBar() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: AppColors.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            const Icon(
              Icons.info_outline,
              color: AppColors.warning,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'This book is currently unavailable for borrowing',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showBorrowDialog(BuildContext context, WidgetRef ref) {
    final user = ref.read(authNotifierProvider).user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please log in first'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDue = today.add(const Duration(days: 1));
    DateTime selectedDue = firstDue;
    bool isBorrowing = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          final durasi = selectedDue.difference(today).inDays;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: AppRadius.rLg),
            title: Text(
              'Borrow "${currentBook.judul}"',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Due Date',
                  style: AppTypography.labelMd.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(height: AppSpacing.xs),
                InkWell(
                  onTap: isBorrowing
                      ? null
                      : () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDue,
                            firstDate: firstDue,
                            lastDate: today.add(const Duration(days: 7)),
                            helpText: 'Select Due Date',
                          );
                          if (picked != null) {
                            setState(() => selectedDue = picked);
                          }
                        },
                  borderRadius: AppRadius.rMd,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.inputBorder),
                      borderRadius: AppRadius.rMd,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 20,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            AppDateUtils.formatDate(selectedDue),
                            style: AppTypography.bodyLarge.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '($durasi ${durasi == 1 ? "day" : "days"})',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Maximum 7 days',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            actionsAlignment: MainAxisAlignment.center,
            actionsPadding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Cancel',
                      type: AppButtonType.outline,
                      onPressed:
                          isBorrowing ? null : () => Navigator.pop(dialogContext),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppButton(
                      label: isBorrowing ? 'Processing...' : 'Borrow Book',
                      icon: isBorrowing ? null : Icons.library_add_rounded,
                      onPressed: isBorrowing
                          ? null
                          : () async {
                              setState(() => isBorrowing = true);

                              final tglPinjam =
                                  DateFormat('yyyy-MM-dd').format(now);
                              final tglJatuhTempo =
                                  DateFormat('yyyy-MM-dd').format(selectedDue);

                              await ref
                                  .read(peminjamanProvider.notifier)
                                  .createPeminjaman(
                                    userId: user.id,
                                    bukuIds: [currentBook.id],
                                    tglPinjam: tglPinjam,
                                    tglJatuhTempo: tglJatuhTempo,
                                  );

                              if (!context.mounted) return;

                              final error =
                                  ref.read(peminjamanProvider).errorMessage;
                              if (error.isEmpty) {
                                ref.invalidate(dashboardProvider);
                              }
                              Navigator.pop(dialogContext);

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    error.isNotEmpty
                                        ? error
                                        : 'Successfully borrowed "${currentBook.judul}"!',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: AppRadius.rMd,
                                  ),
                                  backgroundColor: error.isNotEmpty
                                      ? AppColors.error
                                      : AppColors.success,
                                ),
                              );
                            },
                    ),
                  ),
                ],
              ),
            ],
          );
        },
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

class _MetadataColumn extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle valueStyle;

  const _MetadataColumn({
    required this.label,
    required this.value,
    required this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: valueStyle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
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

class _DetailDivider extends StatelessWidget {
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
