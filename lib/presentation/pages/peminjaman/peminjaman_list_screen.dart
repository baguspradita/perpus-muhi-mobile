import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/entities/peminjaman_entity.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/peminjaman_provider.dart';
import '../../widgets/app_badge.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/book_cover_thumbnail.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_shimmer.dart';
import '../../widgets/staggered_list.dart';

class PeminjamanScreen extends ConsumerStatefulWidget {
  const PeminjamanScreen({super.key});

  @override
  ConsumerState<PeminjamanScreen> createState() => _PeminjamanScreenState();
}

class _PeminjamanScreenState extends ConsumerState<PeminjamanScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  Timer? _refreshTimer;
  static const _pollInterval = Duration(seconds: 15);
  String _searchQuery = '';

  List<PeminjamanEntity> _filterPeminjaman(List<PeminjamanEntity> list) {
    final raw = _searchQuery.trim().toLowerCase();
    if (raw.isEmpty) return list;

    final idQuery = raw.replaceFirst(RegExp(r'^loan\s*#?|^#'), '').trim();
    return list.where((p) {
      final loanIdStr = p.id.toString();
      final matchKode = p.kodePeminjaman.toLowerCase().contains(raw);
      final matchId = idQuery.isNotEmpty && loanIdStr.contains(idQuery);
      final matchName = p.userName.toLowerCase().contains(raw);
      final matchBuku = p.details.any(
        (d) => d.judulBuku.toLowerCase().contains(raw),
      );
      return matchKode || matchId || matchName || matchBuku;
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
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final peminjamanState = ref.watch(peminjamanProvider);
    final activeCount = peminjamanState.peminjamanAktif.length;
    final currentList = _tabController.index == 0
        ? peminjamanState.peminjamanAktif
        : peminjamanState.peminjamanRiwayat;
    final filteredList = _filterPeminjaman(currentList);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text('My Loans'),
        centerTitle: true,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Container(
              height: 48,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: AppRadius.rMd,
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: AppRadius.badge,
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: AppColors.onPrimary,
                unselectedLabelColor: AppColors.onSurfaceVariant,
                labelStyle: AppTypography.labelMd.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: AppSearchBar(
              controller: _searchController,
              hintText: 'Search loan ID or book title...',
              onChanged: (val) => setState(() => _searchQuery = val),
              onClear: () => setState(() => _searchQuery = ''),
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
      ),
    );
  }

  Widget _buildLoadingState() {
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: 4,
      itemBuilder: (_, __) => const Padding(
        padding: EdgeInsets.only(bottom: AppSpacing.sm),
        child: LoadingShimmer(
          height: 124,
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
              title: _searchQuery.trim().isNotEmpty
                  ? 'No Matching Loans'
                  : (_tabController.index == 0
                      ? 'No Active Loans'
                      : 'No Loan History'),
              subtitle: _searchQuery.trim().isNotEmpty
                  ? 'No loans found matching "${_searchQuery.trim()}"'
                  : (_tabController.index == 0
                      ? 'Your active loans will appear here.'
                      : 'Your loan history will appear here.'),
              actionLabel: _searchQuery.trim().isNotEmpty ? 'Clear Search' : 'Reload',
              onAction: () {
                if (_searchQuery.trim().isNotEmpty) {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                } else {
                  ref.read(peminjamanProvider.notifier).loadAllData();
                }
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
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        itemCount: peminjaman.length,
        itemBuilder: (context, index) => StaggerCell(
          index: index,
          child: _buildPeminjamanCard(context, peminjaman[index]),
        ),
      ),
    );
  }

  Widget _buildPeminjamanCard(
    BuildContext context,
    PeminjamanEntity peminjaman,
  ) {
    final detail = peminjaman.details.isNotEmpty ? peminjaman.details.first : null;
    final judul = detail?.judulBuku ?? 'Unknown Book';
    final coverUrl = detail?.coverUrl;

    final isReturned = peminjaman.status.toLowerCase() == 'dikembalikan' ||
        peminjaman.status.toLowerCase() == 'kembali' ||
        peminjaman.tglKembali != null;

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

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Semantics(
        button: true,
        label: '$judul, ${peminjaman.kodePeminjaman}',
        child: Material(
          color: AppColors.surfaceContainerLowest,
          borderRadius: AppRadius.card,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _showPeminjamanDetail(context, peminjaman),
            borderRadius: AppRadius.card,
            child: Ink(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: AppRadius.card,
                border: isLate && !isReturned
                    ? Border.all(color: AppColors.danger, width: 1.5)
                    : Border.all(color: AppColors.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BookCoverThumbnail(
                      coverUrl: coverUrl,
                      width: 68,
                      height: 92,
                      iconSize: 28,
                      borderRadius: AppRadius.rSm,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            judul,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleLg.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            peminjaman.kodePeminjaman,
                            style: AppTypography.dataXs.copyWith(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isReturned
                                ? 'Returned: ${formatDateShort(peminjaman.tglKembali ?? '')}'
                                : 'Due: $tglJatuhTempoFormatted',
                            style: AppTypography.bodySm.copyWith(
                              color: isLate && !isReturned
                                  ? AppColors.danger
                                  : AppColors.onSurfaceVariant,
                              fontWeight: isLate && !isReturned
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                          if (isLate && !isReturned && denda > 0) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Fine: ${_formatCurrency(denda)}',
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.danger,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          _buildStatusBadge(isReturned, isLate, peminjaman),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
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
      return const AppBadge(
        text: 'Returned',
        variant: AppBadgeVariant.success,
        fontSize: 11,
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      );
    }
    if (isLate) {
      return const AppBadge(
        text: 'Overdue',
        variant: AppBadgeVariant.danger,
        fontSize: 11,
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      );
    }
    if (peminjaman.tglJatuhTempo.isNotEmpty) {
      final parsed = DateTime.tryParse(peminjaman.tglJatuhTempo);
      if (parsed != null) {
        final now = DateTime.now();
        final nowDay = DateTime(now.year, now.month, now.day);
        final dueDay = DateTime(parsed.year, parsed.month, parsed.day);
        final diff = dueDay.difference(nowDay).inDays;

        if (diff <= 0) {
          return const AppBadge(
            text: 'Due today',
            variant: AppBadgeVariant.warning,
            fontSize: 11,
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          );
        }
        if (diff <= 3) {
          return AppBadge(
            text: 'Due in $diff ${diff == 1 ? "day" : "days"}',
            variant: AppBadgeVariant.warning,
            fontSize: 11,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          );
        }
        return const AppBadge(
          text: 'Active',
          variant: AppBadgeVariant.success,
          fontSize: 11,
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        );
      }
    }
    final statusText = switch (peminjaman.status.toLowerCase()) {
      'dipinjam' => 'Active',
      'kembali' || 'dikembalikan' => 'Returned',
      'terlambat' => 'Overdue',
      _ => peminjaman.status,
    };
    return AppBadge(
      text: statusText,
      variant: AppBadgeVariant.info,
      fontSize: 11,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  void _showPeminjamanDetail(
    BuildContext context,
    PeminjamanEntity peminjaman,
  ) {
    final isPetugas =
        ref.read(authNotifierProvider).user?.role.toLowerCase() == 'petugas';
    final isActiveLoan = peminjaman.status.toLowerCase() != 'dikembalikan' &&
        peminjaman.status.toLowerCase() != 'kembali' &&
        peminjaman.tglKembali == null;
    final statusText = switch (peminjaman.status.toLowerCase()) {
      'dipinjam' => 'Borrowed',
      'kembali' || 'dikembalikan' => 'Returned',
      'terlambat' => 'Overdue',
      _ => peminjaman.status,
    };

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
        title: Text(peminjaman.kodePeminjaman),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Loan ID', peminjaman.kodePeminjaman),
              _buildDetailRow('Borrower', peminjaman.userName),
              _buildDetailRow('Borrow Date', formatDate(peminjaman.tglPinjam)),
              _buildDetailRow('Due Date', formatDate(peminjaman.tglJatuhTempo)),
              _buildDetailRow('Status', statusText),
              if (peminjaman.denda != null && peminjaman.denda! > 0)
                _buildDetailRow('Fine', _formatCurrency(peminjaman.denda!)),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Book Details:',
                style: AppTypography.heading3.copyWith(fontSize: 14),
              ),
              ...peminjaman.details.map(
                (detail) => Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.menu_book_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              detail.judulBuku,
                              style: AppTypography.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurface,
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
              if (isActiveLoan && !isPetugas) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: AppRadius.badge,
                    border: Border.all(color: AppColors.outlineVariant),
                  ),
                  child: Text(
                    'Please return this book at the library desk. Library staff will confirm check-in.',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (isActiveLoan && isPetugas)
            TextButton(
              onPressed: () {
                showDialog(
                  context: dialogContext,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Confirmation'),
                    content: const Text(
                      'Are you sure you want to return this book?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          Navigator.pop(dialogContext);

                          final notifier =
                              ref.read(peminjamanProvider.notifier);
                          await notifier.kembaliPeminjaman(peminjaman.id);

                          if (context.mounted) {
                            final error =
                                ref.read(peminjamanProvider).errorMessage;
                            if (error.isNotEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error)),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Book successfully returned'),
                                ),
                              );
                            }
                          }
                        },
                        child: const Text('Yes'),
                      ),
                    ],
                  ),
                );
              },
              child: const Text(
                'Return Book',
                style: TextStyle(color: AppColors.danger),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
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
            child: Text(
              label,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.onSurface,
              ),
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
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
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
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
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
