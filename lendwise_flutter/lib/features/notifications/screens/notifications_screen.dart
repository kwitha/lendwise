import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/enums/user_role.dart';
import '../../../shared/widgets/loading_widget.dart';
import '../../../shared/widgets/empty_widget.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../providers/notifications_provider.dart';
import '../widgets/notification_tile.dart';
import '../../../data/providers/dio_provider.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user    = ref.watch(currentUserProvider);
    final filter  = ref.watch(notificationFilterProvider);
    final notifs  = ref.watch(notificationsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        actions: [
          // Admin actions
          if (user?.role == UserRole.admin)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onSelected: (v) => _handleAdminAction(context, ref, v),
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'process',
                  child: ListTile(
                    dense:   true,
                    leading: Icon(Iconsax.refresh_circle),
                    title:   Text('Process Pending'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'dashboard',
                  child: ListTile(
                    dense:   true,
                    leading: Icon(Iconsax.chart),
                    title:   Text('Notification Dashboard'),
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [

          // ── Stats Banner ───────────────────────────────────
          notifs.when(
            loading: () => const SizedBox.shrink(),
            error:   (_,__) => const SizedBox.shrink(),
            data: (data) => _StatsBanner(data: data),
          ),

          // ── Filter Chips ───────────────────────────────────
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 10,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label:    'All',
                    selected: filter == 'all',
                    onTap:    () => ref
                        .read(notificationFilterProvider.notifier)
                        .state = 'all',
                  ),
                  _FilterChip(
                    label:    'Sent',
                    selected: filter == 'sent',
                    color:    AppColors.accentGreen,
                    onTap:    () => ref
                        .read(notificationFilterProvider.notifier)
                        .state = 'sent',
                  ),
                  _FilterChip(
                    label:    'Pending',
                    selected: filter == 'pending',
                    color:    AppColors.accentOrange,
                    onTap:    () => ref
                        .read(notificationFilterProvider.notifier)
                        .state = 'pending',
                  ),
                  _FilterChip(
                    label:    'Failed',
                    selected: filter == 'failed',
                    color:    AppColors.accentRed,
                    onTap:    () => ref
                        .read(notificationFilterProvider.notifier)
                        .state = 'failed',
                  ),
                ],
              ),
            ),
          ),

          // ── List ──────────────────────────────────────────
          Expanded(
            child: notifs.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(20),
                child: ShimmerList(count: 7, itemHeight: 100),
              ),
              error: (e, _) => EmptyWidget(
                title:    'Failed to load notifications',
                subtitle: e.toString(),
                icon:     Iconsax.warning_2,
                action: ElevatedButton(
                  onPressed: () =>
                      ref.refresh(notificationsProvider),
                  child: const Text('Retry'),
                ),
              ),
              data: (data) {
                // Apply filter
                final filtered = filter == 'all'
                    ? data.notifications
                    : data.notifications
                        .where((n) => n.status == filter)
                        .toList();

                if (filtered.isEmpty) {
                  return EmptyWidget(
                    title: filter == 'all'
                        ? 'No notifications yet'
                        : 'No ${filter} notifications',
                    icon: Iconsax.notification,
                  );
                }

                return RefreshIndicator(
                  color:     AppColors.primary,
                  onRefresh: () =>
                      ref.refresh(notificationsProvider.future),
                  child: ListView.builder(
                    padding:     const EdgeInsets.all(16),
                    itemCount:   filtered.length,
                    itemBuilder: (_, i) => NotificationTile(
                      notification: filtered[i],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _handleAdminAction(
    BuildContext context,
    WidgetRef ref,
    String action,
  ) async {
    if (action == 'process') {
      try {
        final dio = ref.read(dioProvider);
        await dio.post('/admin/notifications/process');
        ref.refresh(notificationsProvider);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content:         Text('Pending notifications queued for processing'),
              backgroundColor: AppColors.accentGreen,
            ),
          );
        }
      } catch (_) {}
    }
  }
}

// ── Supporting Widgets ────────────────────────────────────────────

class _StatsBanner extends StatelessWidget {
  final NotificationsData data;

  const _StatsBanner({required this.data});

  @override
  Widget build(BuildContext context) {
    final sent    = data.notifications.where((n) => n.isSent).length;
    final pending = data.notifications.where((n) => n.isPending).length;
    final failed  = data.notifications.where((n) => n.isFailed).length;

    return Container(
      padding: const EdgeInsets.all(16),
      color: AppColors.primary,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _BannerStat(
            label: 'Total',
            value: '${data.notifications.length}',
            color: Colors.white,
          ),
          _BannerStat(
            label: 'Sent',
            value: '$sent',
            color: AppColors.accentGreen,
          ),
          _BannerStat(
            label: 'Pending',
            value: '$pending',
            color: AppColors.accentOrange,
          ),
          _BannerStat(
            label: 'Failed',
            value: '$failed',
            color: AppColors.accentRed,
          ),
        ],
      ),
    );
  }
}

class _BannerStat extends StatelessWidget {
  final String label;
  final String value;
  final Color  color;

  const _BannerStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color:      color,
            fontWeight: FontWeight.w800,
            fontSize:   20,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color:    Colors.white70,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String       label;
  final bool         selected;
  final Color?       color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? AppColors.primary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin:   const EdgeInsets.only(right: 8),
        padding:  const EdgeInsets.symmetric(
          horizontal: 14, vertical: 6,
        ),
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withOpacity(0.12)
              : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? activeColor : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color:      selected ? activeColor : AppColors.textSecondary,
            fontSize:   12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}