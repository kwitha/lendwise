import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../../shared/widgets/loading_widget.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../providers/officer_dashboard_provider.dart';

class OfficerDashboard extends ConsumerWidget {
  const OfficerDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user  = ref.watch(currentUserProvider);
    final stats = ref.watch(officerDashboardProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => ref.refresh(officerDashboardProvider.future),
        child: CustomScrollView(
          slivers: [
            // ── App Bar ─────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 160,
              pinned: true,
              backgroundColor: AppColors.primary,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF1239A6), Color(0xFF1A56DB)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        'My Dashboard',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: Colors.white70),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.name ?? 'Loan Officer',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Iconsax.notification, color: Colors.white),
                  onPressed: () => context.go('/notifications'),
                ),
              ],
            ),

            SliverToBoxAdapter(
              child: stats.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(20),
                  child: ShimmerList(count: 5),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(e.toString()),
                ),
                data: (data) => _OfficerContent(data: data),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfficerContent extends StatelessWidget {
  final OfficerDashboardData data;

  const _OfficerContent({required this.data});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // ── Stats ──────────────────────────────────────────────
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.4,
            children: [
              StatCard(
                title:    'My Groups',
                value:    '${data.totalGroups}',
                subtitle: '${data.activeGroups} active',
                icon:     Iconsax.people,
                color:    AppColors.primary,
              ),
              StatCard(
                title:    'Active Loans',
                value:    '${data.activeLoans}',
                subtitle: '${data.pendingApprovals} to approve',
                icon:     Iconsax.money,
                color:    AppColors.accentGreen,
              ),
              StatCard(
                title:    'My Members',
                value:    '${data.totalMembers}',
                subtitle: 'across all groups',
                icon:     Iconsax.user,
                color:    AppColors.accent,
              ),
              StatCard(
                title:    'Arrears',
                value:    '${data.groupsWithArrears}',
                subtitle: 'groups affected',
                icon:     Iconsax.warning_2,
                color:    AppColors.accentRed,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── My Groups ──────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'My Groups',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              TextButton(
                onPressed: () {},
                child: const Text('See all'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...data.groups.map((group) => _GroupCard(group: group)),
          const SizedBox(height: 24),

          // ── Pending Approvals ──────────────────────────────────
          if (data.pendingApprovals > 0) ...[
            _PendingApprovalsCard(count: data.pendingApprovals),
            const SizedBox(height: 24),
          ],

          // ── Today's Meetings ───────────────────────────────────
          if (data.todayMeetings.isNotEmpty) ...[
            Text(
              "Today's Meetings",
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            ...data.todayMeetings.map(
              (m) => _TodayMeetingCard(meeting: m),
            ),
            const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final GroupSummaryItem group;

  const _GroupCard({required this.group});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: group.hasArrears
              ? AppColors.accentRed.withOpacity(0.3)
              : AppColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: group.hasArrears
                  ? AppColors.accentRed.withOpacity(0.1)
                  : AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Iconsax.people,
              color: group.hasArrears
                  ? AppColors.accentRed
                  : AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${group.memberCount} members • '
                  'Meets ${group.meetingDay}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusBadge(status: group.status),
              if (group.hasArrears) ...[
                const SizedBox(height: 4),
                Text(
                  'Has arrears',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.accentRed,
                    fontSize: 10,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(width: 8),
          Icon(
            Iconsax.arrow_right_3,
            size: 16,
            color: AppColors.textTertiary,
          ),
        ],
      ),
    );
  }
}

class _PendingApprovalsCard extends StatelessWidget {
  final int count;

  const _PendingApprovalsCard({required this.count});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: AppColors.orangeGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.accentOrange.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Iconsax.tick_circle,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count Loan${count > 1 ? 's' : ''} to Approve',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Tap to review pending loan approvals',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Iconsax.arrow_right_3,
              color: Colors.white,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayMeetingCard extends StatelessWidget {
  final TodayMeetingItem meeting;

  const _TodayMeetingCard({required this.meeting});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Iconsax.calendar,
              color: AppColors.accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meeting.groupName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  meeting.meetingTime ?? 'Time not set',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          StatusBadge(status: meeting.status),
        ],
      ),
    );
  }
}