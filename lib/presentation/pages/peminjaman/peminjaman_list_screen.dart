import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_effects.dart';
import '../../../domain/entities/peminjaman_entity.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/peminjaman_provider.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_shimmer.dart';
import '../../widgets/app_badge.dart';
import '../../widgets/procedural_book_cover.dart';
import '../../widgets/staggered_list.dart';

class PeminjamanScreen extends ConsumerStatefulWidget {
  const PeminjamanScreen({super.key});

  @override
  ConsumerState<PeminjamanScreen> createState() => _PeminjamanScreenState();
}

class _PeminjamanScreenState extends ConsumerState<PeminjamanScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  Timer? _refreshTimer;
  static const _pollInterval = Duration(seconds: 15);
  String _searchQuery = '';

  List<PeminjamanEntity> _filterPeminjaman(List<PeminjamanEntity> list) {
    if (_searchQuery.isEmpty) return list;
    final query = _searchQuery.toLowerCase();
    return list.where((p) {
      final matchName = p.userName.toLowerCase().contains(query);
      final matchBuku = p.details.any((d) => d.judulBuku.toLowerCase().contains(query));
      return matchName || matchBuku;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _silentRefresh();
      _startPolling();
    });
  }

  void _startPolling() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(_pollInterval, (_) => _silentRefresh());
  }

  void _stopPolling() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (!mounted) return;
    if (lifecycleState == AppLifecycleState.resumed) {
      _startPolling();
      _silentRefresh();
    } else {
      _stopPolling();
    }
  }

  Future<void> _silentRefresh() async {
    final before = ref.read(peminjamanProvider);
    final beforeAktif = before.peminjamanAktif.map((p) => p.id).toSet();
    final beforeRiwayat = before.peminjamanRiwayat.map((p) => p.id).toSet();

    await ref.read(peminjamanProvider.notifier).refreshAllData();
    if (!mounted) return;

    final after = ref.read(peminjamanProvider);
    final afterAktif = after.peminjamanAktif.map((p) => p.id).toSet();
    final afterRiwayat = after.peminjamanRiwayat.map((p) => p.id).toSet();
    if (!_sameIds(beforeAktif, afterAktif) ||
        !_sameIds(beforeRiwayat, afterRiwayat)) {
      ref.invalidate(dashboardProvider);
    }
  }

  bool _sameIds(Set<int> a, Set<int> b) {
    if (a.length != b.length) return false;
    return a.containsAll(b);
  }

  Future<void> _handleRefresh() => _silentRefresh();

  void _handleTabChange() {
    if (_tabController.indexIsChanging) return;
    if (_tabController.index == 1) {
      ref.read(peminjamanProvider.notifier).loadPeminjamanRiwayat();
    } else {
      ref.read(peminjamanProvider.notifier).loadPeminjamanAktif();
    }
    setState(() {});
  }

  @override
  void dispose() {
    _stopPolling();
    WidgetsBinding.instance.removeObserver(this);
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final peminjamanState = ref.watch(peminjamanProvider);
    final activeCount = peminjamanState.peminjamanAktif.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Loans'),
        centerTitle: true,
        actions: [],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Container(
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: AppRadius.rPill,
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: AppRadius.rPill,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadowPrimary.withValues(alpha: 0.15),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: AppColors.onPrimary,
                unselectedLabelColor: AppColors.onSurfaceVariant,
                labelStyle: AppTypography.labelMd.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
                unselectedLabelStyle: AppTypography.labelMd.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                dividerHeight: 0,
                tabs: [
                  Tab(text: 'Active ($activeCount)'),
                  const Tab(text: 'History'),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: _tabController.index == 0
                ? _buildActiveTab(context)
                : _buildHistoryTab(context),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveTab(BuildContext context) {
    final peminjamanState = ref.watch(peminjamanProvider);
    final filteredList = _filterPeminjaman(peminjamanState.peminjamanAktif);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: AppSearchBar(
            hintText: 'Search member name or book...',
            onChanged: (val) {
              setState(() {
                _searchQuery = val;
              });
            },
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: peminjamanState.isLoading
              ? _buildLoadingState()
              : peminjamanState.errorMessage.isNotEmpty
                  ? _buildErrorState(peminjamanState.errorMessage)
                  : _buildPeminjamanList(filteredList),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(BuildContext context) {
    final peminjamanState = ref.watch(peminjamanProvider);
    final filteredList = _filterPeminjaman(peminjamanState.peminjamanRiwayat);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: AppSearchBar(
            hintText: 'Search member name or book...',
            onChanged: (val) {
              setState(() {
                _searchQuery = val;
              });
            },
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: peminjamanState.isLoading
              ? _buildLoadingState()
              : peminjamanState.errorMessage.isNotEmpty
                  ? _buildErrorState(peminjamanState.errorMessage)
                  : _buildPeminjamanList(filteredList),
        ),
      ],
    );
  }

  Widget _buildLoadingState() {
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: 4,
      itemBuilder: (_, __) => const Padding(
        padding: EdgeInsets.only(bottom: AppSpacing.sm),
        child: LoadingShimmer(
          height: 180,
          width: double.infinity,
          borderRadius: 16,
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return _buildRefreshable(
      Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: EmptyState(
            icon: Icons.error_outline,
            title: 'Failed to Load Data',
            subtitle: error,
            actionLabel: 'Try Again',
            onAction: () {
              ref.read(peminjamanProvider.notifier).loadAllData();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildRefreshable(Widget child) {
    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(height: constraints.maxHeight, child: child),
          ],
        ),
      ),
    );
  }

  Widget _buildPeminjamanList(List<PeminjamanEntity> peminjaman) {
    if (peminjaman.isEmpty) {
      return _buildRefreshable(
        Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: EmptyState(
              icon: Icons.history_outlined,
              title: _tabController.index == 0
                  ? 'No Active Loans'
                  : 'No Loan History',
              subtitle: _tabController.index == 0
                  ? 'Your active loans will appear here.'
                  : 'Your loan history will appear here.',
              actionLabel: 'Reload',
              onAction: () {
                ref.read(peminjamanProvider.notifier).loadAllData();
              },
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
        itemCount: peminjaman.length,
        itemBuilder: (context, index) => StaggerCell(
          index: index,
          child: _buildPeminjamanCard(context, peminjaman[index]),
        ),
      ),
    );
  }

  Widget _buildPeminjamanCard(
      BuildContext context, PeminjamanEntity peminjaman) {
    final detail = peminjaman.details.isNotEmpty ? peminjaman.details.first : null;
    final judul = detail?.judulBuku ?? 'Unknown Book';
    final penulis = detail?.penulis ?? 'Unknown Author';
    final coverUrl = detail?.coverUrl;
    final bookId = detail?.bukuId ?? peminjaman.id;

    final isReturned = peminjaman.status.toLowerCase() == 'dikembalikan' ||
        peminjaman.status.toLowerCase() == 'kembali' ||
        peminjaman.tglKembali != null;

    final tglPinjamFormatted = formatDateShort(peminjaman.tglPinjam);
    final tglJatuhTempoFormatted = formatDateShort(peminjaman.tglJatuhTempo);
    final denda = peminjaman.hitungDenda();

    bool isLate = false;
    if (!isReturned) {
      final jatuhTempo = DateTime.tryParse(peminjaman.tglJatuhTempo);
      if (jatuhTempo != null) {
        final today = DateTime.now();
        final jatuh = DateTime(jatuhTempo.year, jatuhTempo.month, jatuhTempo.day);
        final nowDay = DateTime(today.year, today.month, today.day);
        if (nowDay.isAfter(jatuh)) isLate = true;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.card,
        border: isLate && !isReturned
            ? Border.all(color: AppColors.danger, width: 1.5)
            : null,
        boxShadow: AppGradients.elevation2,
      ),
      clipBehavior: Clip.hardEdge,
      child: InkWell(
        onTap: () => _showPeminjamanDetail(context, peminjaman),
        borderRadius: AppRadius.card,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 180),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Cover thumbnail
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                  child: SizedBox(
                    width: 120,
                    child: coverUrl != null && coverUrl.isNotEmpty
                        ? Image.network(
                            coverUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                _buildCoverPlaceholder(bookId, judul),
                          )
                        : _buildCoverPlaceholder(bookId, judul),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                judul,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyLg.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            _buildStatusBadge(isReturned, isLate, peminjaman),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          penulis.isNotEmpty ? penulis : 'Unknown Author',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: _MetaDate(
                                label: 'Borrowed',
                                value: tglPinjamFormatted,
                              ),
                            ),
                            Expanded(
                              child: _MetaDate(
                                label: isReturned ? 'Returned' : 'Due',
                                value: isReturned
                                    ? formatDateShort(peminjaman.tglKembali ?? '')
                                    : tglJatuhTempoFormatted,
                                danger: isLate && !isReturned,
                              ),
                            ),
                          ],
                        ),
                        if (isLate && !isReturned && denda > 0) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Fine: ${_formatCurrency(denda)}',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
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

  Widget _buildStatusBadge(
    bool isReturned,
    bool isLate,
    PeminjamanEntity peminjaman,
  ) {
    if (isReturned) {
      return AppBadge(
        text: 'Returned',
        variant: AppBadgeVariant.success,
        fontSize: 10,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      );
    }
    if (isLate) {
      return AppBadge(
        text: 'Overdue',
        variant: AppBadgeVariant.danger,
        fontSize: 10,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      );
    }
    if (peminjaman.tglJatuhTempo.isNotEmpty) {
      final jatuh = DateTime.tryParse(peminjaman.tglJatuhTempo);
      if (jatuh != null) {
        final diff = jatuh.difference(DateTime.now()).inDays;
        return AppBadge(
          text: '$diff ${diff == 1 ? "Day" : "Days"} Left',
          variant: AppBadgeVariant.info,
          fontSize: 10,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        );
      }
    }
    final statusText = switch (peminjaman.status.toLowerCase()) {
      'dipinjam' => 'Borrowed',
      'kembali' || 'dikembalikan' => 'Returned',
      'terlambat' => 'Overdue',
      _ => peminjaman.status,
    };
    return AppBadge(
      text: statusText,
      variant: AppBadgeVariant.warning,
      fontSize: 10,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  Widget _buildCoverPlaceholder(int id, String title) {
    return ProceduralBookCover(
      title: title,
      author: '',
      bookId: id,
      fit: BoxFit.cover,
    );
  }

  void _showPeminjamanDetail(
      BuildContext context, PeminjamanEntity peminjaman) {
    final statusText = switch (peminjaman.status.toLowerCase()) {
      'dipinjam' => 'Borrowed',
      'kembali' || 'dikembalikan' => 'Returned',
      'terlambat' => 'Overdue',
      _ => peminjaman.status,
    };

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
        title: const Text('Loan Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Borrower', peminjaman.userName),
              _buildDetailRow('Borrow Date', formatDate(peminjaman.tglPinjam)),
              _buildDetailRow('Due Date', formatDate(peminjaman.tglJatuhTempo)),
              _buildDetailRow('Status', statusText),
              if (peminjaman.denda != null && peminjaman.denda! > 0)
                _buildDetailRow('Fine', 'Rp ${peminjaman.denda}'),
              const SizedBox(height: AppSpacing.sm),
              Text('Book Details:',
                  style: AppTypography.heading3.copyWith(fontSize: 14)),
              ...peminjaman.details.map(
                (detail) => Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.menu_book, size: 16),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              detail.judulBuku,
                              style: AppTypography.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              detail.idEksamplar != null &&
                                      detail.idEksamplar!.isNotEmpty
                                  ? 'Copy ID: ${detail.idEksamplar}${detail.jumlah > 1 ? ' (x${detail.jumlah})' : ''}'
                                  : 'Quantity: x${detail.jumlah}',
                              style: AppTypography.labelSm.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (peminjaman.status.toLowerCase() != 'dikembalikan' &&
              peminjaman.status.toLowerCase() != 'kembali')
            TextButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Confirmation'),
                    content: const Text('Are you sure you want to return this book?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          Navigator.pop(context); // Close the detail dialog
                          
                          final notifier = ref.read(peminjamanProvider.notifier);
                          await notifier.kembaliPeminjaman(peminjaman.id);
                          
                          if (mounted) {
                            final error = ref.read(peminjamanProvider).errorMessage;
                            if (error.isNotEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Book successfully returned')));
                            }
                          }
                        },
                        child: const Text('Yes'),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Return Book', style: TextStyle(color: Colors.red)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label,
                style: AppTypography.bodyMedium
                    .copyWith(color: AppColors.onSurfaceVariant)),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodyMedium.copyWith(color: AppColors.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  String formatDate(String dateStr) {
    if (dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr);
      final months = [
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ];
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    } catch (e) {
      return dateStr;
    }
  }

  String formatDateShort(String dateStr) {
    if (dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr);
      final shortMonths = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${date.day} ${shortMonths[date.month - 1]} ${date.year}';
    } catch (e) {
      return dateStr;
    }
  }

  String _formatCurrency(int value) {
    final format = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return format.format(value);
  }
}

class _MetaDate extends StatelessWidget {
  final String label;
  final String value;
  final bool danger;

  const _MetaDate({
    required this.label,
    required this.value,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: AppTypography.labelSm.copyWith(
            color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
            fontSize: 9,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.dataXs.copyWith(
            fontWeight: FontWeight.w600,
            color: danger ? AppColors.danger : AppColors.onSurface,
          ),
        ),
      ],
    );
  }
}
