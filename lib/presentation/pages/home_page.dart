import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/route_names.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_effects.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_utils.dart';
import '../../domain/entities/buku_entity.dart';
import '../../domain/entities/peminjaman_entity.dart';
import '../../domain/entities/user_entity.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_buku_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/katalog_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/peminjaman_provider.dart';
import '../widgets/app_search_bar.dart';
import '../widgets/book_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/section_header.dart';
import '../widgets/staggered_list.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(notificationProvider.notifier).loadUnreadCount();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    await Future.wait([
      ref.read(dashboardProvider.notifier).loadDashboard(),
      ref.read(dashboardBukuProvider.notifier).loadDashboardData(),
      ref.read(peminjamanProvider.notifier).refreshPeminjamanAktif(),
      ref.read(notificationProvider.notifier).loadUnreadCount(),
    ]);
  }

  void _submitSearchToCatalog() {
    final trimmed = _searchController.text.trim();
    FocusScope.of(context).unfocus();
    ref.read(katalogProvider.notifier).loadData(
          search: trimmed.isEmpty ? null : trimmed,
        );
    context.go(RouteNames.katalog);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final user = authState.user;
    final dashboardState = ref.watch(dashboardProvider);
    final dashboardBukuState = ref.watch(dashboardBukuProvider);
    final activeLoansList = ref.watch(
      peminjamanProvider.select((state) => state.peminjamanAktif),
    );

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
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopHeader(context, user),
                      const SizedBox(height: AppSpacing.md),
                      _buildSearchSection(),
                      const SizedBox(height: AppSpacing.lg),
                      _buildActiveLoanHeroCard(
                        context,
                        dashboardState,
                        activeLoansList,
                      ),
                    ],
                  ),
                ),
              ),
              _buildBookSections(context, dashboardBukuState),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.xl),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader(BuildContext context, UserEntity? user) {
    final hour = DateTime.now().hour;
    final greeting = switch (hour) {
      < 12 => 'Good morning,',
      < 17 => 'Good afternoon,',
      < 21 => 'Good evening,',
      _ => 'Good night,',
    };

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                user?.nama.isNotEmpty == true ? user!.nama : 'Member',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headlineMd.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _buildNotificationButton(context),
      ],
    );
  }

  Widget _buildNotificationButton(BuildContext context) {
    return Consumer(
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
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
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
    );
  }

  Widget _buildSearchSection() {
    final trimmed = _searchQuery.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSearchBar(
          controller: _searchController,
          hintText: 'Search book title...',
          onChanged: (value) => setState(() => _searchQuery = value),
          onClear: () => setState(() => _searchQuery = ''),
          onSubmitted: _submitSearchToCatalog,
        ),
        if (trimmed.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _submitSearchToCatalog,
              icon: const Icon(Icons.search_rounded, size: 18),
              label: Text(
                'Search "$trimmed" in Catalog',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accentText,
                minimumSize: const Size(44, 44),
              ),
            ),
          ),
        ],
      ],
    );
  }

  DateTime? _resolveNearestDueDate(List<PeminjamanEntity> loans) {
    DateTime? nearest;
    for (final loan in loans) {
      if (loan.tglJatuhTempo.isEmpty) continue;
      final parsed = DateTime.tryParse(loan.tglJatuhTempo);
      if (parsed == null) continue;
      if (nearest == null || parsed.isBefore(nearest)) {
        nearest = parsed;
      }
    }
    return nearest;
  }

  Widget _buildActiveLoanHeroCard(
    BuildContext context,
    DashboardState dashboardState,
    List<PeminjamanEntity> activeLoansList,
  ) {
    final dashboard = dashboardState.dashboard;
    final activeLoans = dashboard?.peminjamanAktif ?? activeLoansList.length;
    final overdueLoans = dashboard?.peminjamanTerlambat ?? 0;
    final nearestDue = _resolveNearestDueDate(activeLoansList);

    final String headline;
    if (activeLoans > 0) {
      headline =
          '$activeLoans ${activeLoans == 1 ? 'Book' : 'Books'} Currently Borrowed';
    } else {
      headline = 'No Active Loans';
    }

    final String subtitle;
    if (overdueLoans > 0) {
      subtitle =
          '$overdueLoans overdue ${overdueLoans == 1 ? 'loan needs' : 'loans need'} immediate return';
    } else if (activeLoans > 0 && nearestDue != null) {
      subtitle = 'Next return due: ${AppDateUtils.formatDate(nearestDue)}';
    } else if (activeLoans > 0) {
      subtitle = 'Review due dates and active loan details';
    } else {
      final totalBooks = dashboard?.totalBuku ?? 0;
      subtitle = totalBooks > 0
          ? 'Explore $totalBooks books available in the catalog'
          : 'Explore the catalog to borrow your next book';
    }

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
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.accentLight,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'ACTIVE LOAN',
                      style: AppTypography.labelMd.copyWith(
                        color: AppColors.accentLight,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  headline,
                  style: AppTypography.headlineMd.copyWith(
                    color: AppColors.onPrimary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.inputBorder,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton.icon(
                  onPressed: () => context.go(RouteNames.peminjaman),
                  icon: const Icon(Icons.assignment_outlined, size: 18),
                  label: const Text('View My Loans'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.onAccent,
                    elevation: 0,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.rMd,
                    ),
                    textStyle: AppTypography.buttonMd.copyWith(
                      color: AppColors.onAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBookSections(
    BuildContext context,
    DashboardBukuState state,
  ) {
    final usedTags = <String>{};
    String resolveTag(int id) {
      final base = 'book_cover_$id';
      String tag = base;
      int i = 0;
      while (usedTags.contains(tag)) {
        tag = '${base}_dup$i';
        i++;
      }
      usedTags.add(tag);
      return tag;
    }

    _BookSectionData buildSection({
      required String title,
      required List<BukuEntity> books,
      required IconData emptyIcon,
      required String emptyTitle,
      required String emptySubtitle,
    }) {
      return _BookSectionData(
        title: title,
        books: books,
        heroTags: books.map((b) => resolveTag(b.id)).toList(),
        emptyIcon: emptyIcon,
        emptyTitle: emptyTitle,
        emptySubtitle: emptySubtitle,
      );
    }

    final sections = [
      buildSection(
        title: 'Recommended for You',
        books: state.rekomendasiBuku,
        emptyIcon: Icons.recommend_outlined,
        emptyTitle: 'No Recommendations Yet',
        emptySubtitle:
            'Recommendations will appear based on your reading interests.',
      ),
      buildSection(
        title: 'New Books',
        books: state.bukuBaru,
        emptyIcon: Icons.new_releases_outlined,
        emptyTitle: 'No New Books Yet',
        emptySubtitle: 'The latest books will appear here.',
      ),
      buildSection(
        title: 'Popular This Month',
        books: state.bukuPopuler,
        emptyIcon: Icons.trending_up_outlined,
        emptyTitle: 'No Popular Books Yet',
        emptySubtitle: 'The most read books will appear here.',
      ),
    ];

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final section = sections[index];
          return _buildHorizontalBookSection(
            context,
            section,
            isLast: index == sections.length - 1,
          );
        },
        childCount: sections.length,
      ),
    );
  }

  Widget _buildHorizontalBookSection(
    BuildContext context,
    _BookSectionData section, {
    required bool isLast,
  }) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.8);
    final shelfHeight = 232.0 + (textScale - 1.0) * 68.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: section.title,
          actionLabel: 'See all',
          onAction: () => context.go(RouteNames.katalog),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (section.books.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: AppRadius.card,
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: EmptyState(
                icon: section.emptyIcon,
                title: section.emptyTitle,
                subtitle: section.emptySubtitle,
                useIllustration: false,
              ),
            ),
          )
        else
          SizedBox(
            height: shelfHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              itemCount: section.books.length,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, index) {
                final book = section.books[index];
                final isAvailable = (book.stokTersedia ?? book.jumlah) > 0;
                return StaggerCell(
                  index: index,
                  child: SizedBox(
                    width: 152,
                    child: BookCard(
                      title: book.judul,
                      author: book.penulis,
                      coverUrl: book.coverUrl,
                      isAvailable: isAvailable,
                      bookId: book.id,
                      isGridMode: true,
                      heroTag: section.heroTags[index],
                      badgeLabel: book.matchPercentage,
                      onTap: () => context.push(
                        '/katalog/${book.id}',
                        extra: book,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        if (!isLast) const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _BookSectionData {
  final String title;
  final List<BukuEntity> books;
  final List<String> heroTags;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;

  _BookSectionData({
    required this.title,
    required this.books,
    required this.heroTags,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
  });
}
