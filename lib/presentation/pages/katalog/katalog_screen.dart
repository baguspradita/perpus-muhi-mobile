import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routes/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/entities/buku_entity.dart';
import '../../providers/katalog_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/app_badge.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/book_cover_thumbnail.dart';
import '../../widgets/category_chips.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_shimmer.dart';
import '../../widgets/staggered_list.dart';

class KatalogScreen extends ConsumerStatefulWidget {
  const KatalogScreen({super.key});

  @override
  ConsumerState<KatalogScreen> createState() => _KatalogScreenState();
}

class _KatalogScreenState extends ConsumerState<KatalogScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _currentSearch = '';
  int? _selectedCategoryId;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    final initialQuery = ref.read(katalogProvider).searchQuery;
    if (initialQuery.isNotEmpty) {
      _currentSearch = initialQuery;
      _searchController.text = initialQuery;
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() => _currentSearch = value);
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      ref.read(katalogProvider.notifier).loadData(
            search: value.isEmpty ? null : value,
            kategoriId: _selectedCategoryId,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(
      katalogProvider.select((state) => state.searchQuery),
      (previous, next) {
        if ((_debounceTimer?.isActive ?? false) || next == _currentSearch) {
          return;
        }
        setState(() {
          _currentSearch = next;
          _searchController.text = next;
          _searchController.selection = TextSelection.collapsed(
            offset: next.length,
          );
        });
      },
    );

    final katalogState = ref.watch(katalogProvider);
    final categories = _buildCategories(katalogState);
    final selectedIndex = _resolveSelectedIndex(categories);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.6);
    final stickyExtent = 126.0 + (textScale - 1.0) * 18.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _onRefresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _buildHeader(katalogState),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _StickyFilterDelegate(
                  extent: stickyExtent,
                  child: _buildStickyBar(katalogState, categories, selectedIndex),
                ),
              ),
              if (katalogState.isLoading)
                SliverToBoxAdapter(child: _buildLoadingState())
              else if (katalogState.errorMessage.isNotEmpty)
                SliverToBoxAdapter(
                  child: _buildErrorState(katalogState.errorMessage),
                )
              else
                _buildCatalogGridSliver(katalogState),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onRefresh() async {
    final notifier = ref.read(katalogProvider.notifier);
    await notifier.loadData(
      search: _currentSearch.isEmpty ? null : _currentSearch,
      kategoriId: _selectedCategoryId,
      refresh: true,
    );
    await notifier.loadFilters(refresh: true);
  }

  Widget _buildHeader(KatalogState katalogState) {
    final count = katalogState.bukuList.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MUHI LIBRARY',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.accentText,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Book Catalog',
                  style: AppTypography.headlineLg.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  katalogState.isLoading
                      ? 'Loading collection...'
                      : '$count ${count == 1 ? 'title' : 'titles'} in catalog',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Consumer(
            builder: (context, ref, _) {
              final unreadCount = ref.watch(notificationProvider).unreadBadge;
              return Semantics(
                button: true,
                label: unreadCount > 0
                    ? 'Notifications, $unreadCount unread'
                    : 'Notifications',
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest,
                        borderRadius: AppRadius.rMd,
                        border: Border.all(color: AppColors.outlineVariant),
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.notifications_outlined,
                          color: AppColors.primary,
                        ),
                        tooltip: 'Notifications',
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        onPressed: () => context.push(RouteNames.notifications),
                      ),
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: ExcludeSemantics(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.danger,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.surfaceContainerLowest,
                                width: 1.5,
                              ),
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              unreadCount > 9 ? '9+' : '$unreadCount',
                              style: AppTypography.labelSm.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 9,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStickyBar(
    KatalogState katalogState,
    List<CategoryItem> categories,
    int selectedIndex,
  ) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(
          bottom: BorderSide(color: AppColors.outlineVariant),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppSearchBar(
            controller: _searchController,
            hintText: 'Search book title...',
            onChanged: _onSearchChanged,
            onClear: () {
              _debounceTimer?.cancel();
              setState(() => _currentSearch = '');
              ref.read(katalogProvider.notifier).loadData(
                    kategoriId: _selectedCategoryId,
                  );
            },
            isLoading: katalogState.isLoading,
          ),
          const SizedBox(height: AppSpacing.sm),
          katalogState.isFiltersLoading
              ? _buildCategoryLoadingState()
              : CategoryChipsScroll(
                  categories: categories,
                  selectedIndex: selectedIndex,
                  onCategorySelected: (index) {
                    final selectedCategoryId =
                        index == 0 ? null : categories[index].id;
                    setState(() => _selectedCategoryId = selectedCategoryId);
                    ref.read(katalogProvider.notifier).loadData(
                          search:
                              _currentSearch.isEmpty ? null : _currentSearch,
                          kategoriId: selectedCategoryId,
                        );
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: List.generate(3, (rowIndex) {
          return const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: LoadingShimmer(
                    width: double.infinity,
                    height: 230,
                    borderRadius: 16,
                  ),
                ),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: LoadingShimmer(
                    width: double.infinity,
                    height: 230,
                    borderRadius: 16,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCategoryLoadingState() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final widths = [72.0, 84.0, 80.0, 76.0];
          return Center(
            child: LoadingShimmer(
              width: widths[index],
              height: 36,
              borderRadius: AppRadius.sm,
            ),
          );
        },
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: EmptyState(
          icon: Icons.error_outline,
          title: 'Failed to Load Books',
          subtitle: error,
          actionLabel: 'Try Again',
          onAction: () {
            ref.read(katalogProvider.notifier).loadData(
                  search: _currentSearch.isEmpty ? null : _currentSearch,
                  kategoriId: _selectedCategoryId,
                  refresh: true,
                );
          },
        ),
      ),
    );
  }

  Widget _buildCatalogGridSliver(KatalogState state) {
    if (state.bukuList.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: EmptyState(
              icon: Icons.menu_book_rounded,
              title: 'No Books Available',
              subtitle: state.searchQuery.isNotEmpty
                  ? 'No books found matching "${state.searchQuery}"'
                  : 'Books will appear here.',
              actionLabel:
                  state.searchQuery.isNotEmpty || _selectedCategoryId != null
                      ? 'Clear Filter'
                      : 'Reload',
              onAction: () {
                _debounceTimer?.cancel();
                _searchController.clear();
                setState(() {
                  _currentSearch = '';
                  _selectedCategoryId = null;
                });
                ref.read(katalogProvider.notifier).loadData(
                      refresh: true,
                    );
              },
            ),
          ),
        ),
      );
    }

    final books = state.bukuList;
    final rowCount = (books.length / 2).ceil();

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, rowIndex) {
            final leftIndex = rowIndex * 2;
            final rightIndex = leftIndex + 1;
            final leftBook = books[leftIndex];
            final rightBook = rightIndex < books.length ? books[rightIndex] : null;

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: StaggerCell(
                        index: leftIndex,
                        child: _buildCatalogCard(leftBook),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: rightBook != null
                          ? StaggerCell(
                              index: rightIndex,
                              child: _buildCatalogCard(rightBook),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            );
          },
          childCount: rowCount,
        ),
      ),
    );
  }

  Widget _buildCatalogCard(BukuEntity book) {
    final isAvailable = (book.stokTersedia ?? book.jumlah) > 0;
    final ddcCode = book.kodeDdc?.trim();
    final ddcText = (ddcCode != null && ddcCode.isNotEmpty)
        ? 'DDC $ddcCode'
        : 'DDC -';

    return Semantics(
      button: true,
      label: '${book.judul}, ${isAvailable ? "Available" : "Borrowed"}',
      child: Material(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.card,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/katalog/${book.id}', extra: book),
          borderRadius: AppRadius.card,
          child: Ink(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: AppRadius.card,
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Hero(
                    tag: 'book_cover_${book.id}',
                    child: BookCoverThumbnail(
                      coverUrl: book.coverUrl,
                      width: double.infinity,
                      height: 124,
                      borderRadius: AppRadius.rMd,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    book.judul,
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
                    book.penulis.isNotEmpty ? book.penulis : 'Unknown Author',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ddcText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.dataXs.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      AppBadge(
                        text: isAvailable ? 'Available' : 'Borrowed',
                        variant: isAvailable
                            ? AppBadgeVariant.success
                            : AppBadgeVariant.warning,
                        fontSize: 10,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<CategoryItem> _buildCategories(KatalogState state) {
    final apiCategories = state.filters['kategori'];
    final dynamicCategories = apiCategories is List
        ? CategoryItem.fromApiData(apiCategories)
        : const <CategoryItem>[];

    return [const CategoryItem(label: 'All'), ...dynamicCategories];
  }

  int _resolveSelectedIndex(List<CategoryItem> categories) {
    if (_selectedCategoryId == null) {
      return 0;
    }

    final index = categories.indexWhere(
      (category) => category.id == _selectedCategoryId,
    );
    return index >= 0 ? index : 0;
  }
}

class _StickyFilterDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double extent;

  _StickyFilterDelegate({required this.child, required this.extent});

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _StickyFilterDelegate oldDelegate) =>
      oldDelegate.extent != extent || oldDelegate.child != child;
}
