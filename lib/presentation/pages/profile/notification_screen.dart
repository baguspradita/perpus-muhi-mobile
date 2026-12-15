import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routes/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../domain/entities/notification_entity.dart';
import '../../../../presentation/providers/notification_provider.dart';
import '../../../../presentation/widgets/empty_state.dart';
import '../../../../presentation/widgets/loading_shimmer.dart';

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  static const Color _unreadFillColor = Color(0xFFF0FDFA);
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(notificationProvider.notifier).loadNotifications(refresh: true);
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !ref.read(notificationProvider).isLoadingMore &&
        ref.read(notificationProvider).hasMore) {
      ref.read(notificationProvider.notifier).loadMore();
    }
  }

  Future<void> _onRefresh() async {
    await ref.read(notificationProvider.notifier).loadNotifications(refresh: true);
  }

  void _handleBack(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(RouteNames.home);
      }
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationProvider);
    final notifier = ref.read(notificationProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leadingWidth: 68,
        leading: Center(
          child: _BackButton(onPressed: () => _handleBack(context)),
        ),
        title: const Text(
          'Notifications',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        centerTitle: true,
        actions: [
          if (state.unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: TextButton(
                onPressed: () => notifier.markAllAsRead(),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.accentText,
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  textStyle: AppTypography.labelLg.copyWith(
                    color: AppColors.accentText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Mark all read'),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: state.isLoading && state.notifications.isEmpty
            ? _buildLoadingState()
            : state.errorMessage != null && state.notifications.isEmpty
                ? _buildErrorState(state.errorMessage!)
                : state.notifications.isEmpty
                    ? _buildEmptyState()
                    : _buildNotificationsList(state, notifier),
      ),
    );
  }

  Widget _buildLoadingState() {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: 5,
      itemBuilder: (context, index) => const Padding(
        padding: EdgeInsets.only(bottom: AppSpacing.md),
        child: LoadingShimmer(
          height: 80,
          width: double.infinity,
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: EmptyState(
                  icon: Icons.error_outline,
                  title: 'Failed to Load Notifications',
                  subtitle: message,
                  actionLabel: 'Try Again',
                  onAction: () => ref
                      .read(notificationProvider.notifier)
                      .loadNotifications(refresh: true),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: EmptyState(
                  icon: Icons.notifications_outlined,
                  title: 'No Notifications Yet',
                  subtitle:
                      'Notifications will appear here when there is new activity',
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNotificationsList(
    NotificationState state,
    NotificationNotifier notifier,
  ) {
    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: state.notifications.length + (state.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.notifications.length) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final notification = state.notifications[index];
        return _NotificationItem(
          notification: notification,
          unreadFillColor: _unreadFillColor,
          onMarkAsRead: () => notifier.markAsRead(notification.id),
          onTap: notification.actionUrl != null
              ? () => _handleNotificationTap(notification.actionUrl!)
              : null,
        );
      },
    );
  }

  void _handleNotificationTap(String actionUrl) {
    try {
      final segments = actionUrl.split('/').where((s) => s.isNotEmpty).toList();
      if (segments.isEmpty) {
        context.push(RouteNames.home);
        return;
      }
      final basePath = '/${segments.first}';
      const validRoutes = {
        RouteNames.home,
        RouteNames.katalog,
        RouteNames.peminjaman,
        RouteNames.profile,
        RouteNames.about,
        RouteNames.faq,
      };
      final target = validRoutes.contains(basePath) ? basePath : RouteNames.home;
      context.push(target);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to open page: $e')),
      );
    }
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

class _NotificationItem extends StatelessWidget {
  final NotificationEntity notification;
  final Color unreadFillColor;
  final VoidCallback onMarkAsRead;
  final VoidCallback? onTap;

  const _NotificationItem({
    required this.notification,
    required this.unreadFillColor,
    required this.onMarkAsRead,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isUnread = !notification.isRead;
    final typeColor = _getColor(notification.type);
    final typeBgColor = _getSoftBackgroundColor(notification.type);
    final icon = _getIcon(notification.type);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: isUnread ? unreadFillColor : AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.rMd,
        border: Border.all(
          color: isUnread ? AppColors.accent : AppColors.outlineVariant,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.rMd,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.rMd,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: typeBgColor,
                    borderRadius: AppRadius.rSm,
                  ),
                  child: Icon(icon, color: typeColor, size: 22),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: AppTypography.bodyMd.copyWith(
                                fontWeight:
                                    isUnread ? FontWeight.w600 : FontWeight.w500,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            notification.createdAt,
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        notification.message,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isUnread) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Column(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      IconButton(
                        onPressed: onMarkAsRead,
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          color: AppColors.accentText,
                          size: 20,
                        ),
                        tooltip: 'Mark as Read',
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _getIcon(NotificationType type) {
    switch (type) {
      case NotificationType.warning:
        return Icons.warning_amber_rounded;
      case NotificationType.success:
        return Icons.check_circle_outline_rounded;
      case NotificationType.error:
        return Icons.error_outline_rounded;
      case NotificationType.info:
        return Icons.info_outline_rounded;
    }
  }

  Color _getColor(NotificationType type) {
    switch (type) {
      case NotificationType.warning:
        return AppColors.warning;
      case NotificationType.success:
        return AppColors.success;
      case NotificationType.error:
        return AppColors.danger;
      case NotificationType.info:
        return AppColors.accentText;
    }
  }

  Color _getSoftBackgroundColor(NotificationType type) {
    switch (type) {
      case NotificationType.warning:
        return AppColors.warningContainer;
      case NotificationType.success:
        return AppColors.successContainer;
      case NotificationType.error:
        return AppColors.dangerContainer;
      case NotificationType.info:
        return AppColors.accentContainer;
    }
  }
}
