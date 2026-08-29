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
import '../providers/leader_dashboard_provider.dart';

class LeaderDashboard extends ConsumerWidget {
  const LeaderDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user  = ref.watch(currentUserProvider);
    final stats = ref.watch(leaderDashboardProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => ref.refresh(leaderDashboardProvider.future),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 160,
              pinned: true,
              backgroundColor: AppColors.primary,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF7C3AED), Color(0xFF1A56DB)],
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
                        user?.role.displayName ?? 'Leader',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: Colors.white70),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.name ?? '',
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
                data: (data) => _LeaderContent(data: data),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderContent extends StatelessWidget {
  final LeaderDashboardData data;

  const _LeaderContent({required this.data});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // ── Group Banner ───────────────────────────────────────
          _GroupBanner(data: data),
          const SizedBox(height: 24),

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
                title:    'Group Savings',
                value:    CurrencyFormatter.formatShort(data.totalSavings),
                subtitle: '${data.totalMembers} members',
                icon:     Iconsax.wallet,
                color:    AppColors.accentGreen,
              ),
              StatCard(
                title:    'Active Loans',
                value:    '${data.activeLoans}',
                subtitle: CurrencyFormatter.formatShort(data.totalOutstanding) + ' outstanding',
                icon:     Iconsax.money,
                color:    AppColors.primary,
              ),
              StatCard(
                title:    'Next Meeting',
                value:    data.nextMeetingDate != null
                    ? DateFormatter.formatShort(data.nextMeetingDate)
                    : 'Not set',
                subtitle: data.group?.meetingDay?.toUpperCase() ?? '',
                icon:     Iconsax.calendar,
                color:    AppColors.accent,
              ),
              StatCard(
                title:    'Arrears',
                value:    data.hasArrears ? 'YES' : 'None',
                subtitle: data.hasArrears
                    ? 'Disbursement blocked'
                    : 'All clear',
                icon:     data.hasArrears
                    ? Iconsax.warning_2
                    : Iconsax.tick_circle,
                color:    data.hasArrears
                    ? AppColors.accentRed
                    : AppColors.accentGreen,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Pending Loan Approvals ─────────────────────────────
          if (data.pendingApprovals > 0) ...[
            _PendingApprovalsAlert(count: data.pendingApprovals),
            const SizedBox(height: 24),
          ],

          // ── Members with Loans ─────────────────────────────────
          Text(
            'Members with Active Loans',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (data.membersWithLoans.isEmpty)
            const _EmptyMembersCard(message: 'No members with active loans')
          else
            ...data.membersWithLoans.map(
              (m) => _MemberLoanCard(member: m),
            ),
          const SizedBox(height: 24),

          // ── Members without Loans ──────────────────────────────
          Text(
            'Members without Loans',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (data.membersWithoutLoans.isEmpty)
            const _EmptyMembersCard(
              message: 'All members have active loans',
            )
          else
            ...data.membersWithoutLoans.map(
              (m) => _MemberSavingsCard(member: m),
            ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _GroupBanner extends StatelessWidget {
  final LeaderDashboardData data;

  const _GroupBanner({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF1A56DB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.accentPurple.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                data.group?.name ?? 'My Group',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              StatusBadge(status: data.group?.status ?? 'active'),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Circle ${data.group?.circleLevel ?? 1} • '
            'Meets ${data.group?.meetingDay ?? ''}'
            '${data.group?.meetingVenue != null ? ' at ${data.group!.meetingVenue}' : ''}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _BannerStat(
                label: 'Members',
                value: '${data.totalMembers}',
              ),
              const SizedBox(width: 24),
              _BannerStat(
                label: 'Total Savings',
                value: CurrencyFormatter.formatShort(data.totalSavings),
              ),
              const SizedBox(width: 24),
              _BannerStat(
                label: 'Active Loans',
                value: '${data.activeLoans}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BannerStat extends StatelessWidget {
  final String label;
  final String value;

  const _BannerStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.white70,
          ),
        ),
      ],
    );
  }
}

class _PendingApprovalsAlert extends StatelessWidget {
  final int count;

  const _PendingApprovalsAlert({required this.count});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.accentOrange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.accentOrange.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Iconsax.tick_circle,
              color: AppColors.accentOrange,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'You have $count pending loan approval${count > 1 ? 's' : ''}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.accentOrange,
                ),
              ),
            ),
            Icon(
              Iconsax.arrow_right_3,
              color: AppColors.accentOrange,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberLoanCard extends StatelessWidget {
  final MemberLoanItem member;

  const _MemberLoanCard({required this.member});

  @override
  Widget build(BuildContext context) {
    final progress = member.loan != null
        ? ((member.loan!.totalPaid ?? 0) / member.loan!.totalRepayable)
            .clamp(0.0, 1.0)
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primary.withOpacity(0.1),
                child: Text(
                  member.memberName.substring(0, 1).toUpperCase(),
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.memberName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (member.loan != null)
                      Text(
                        'Circle ${member.loan!.circle} • '
                        'KES ${member.loan!.amount.toInt()} • '
                        'Due ${DateFormatter.formatShort(member.loan!.endDate)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.format(
                        member.loan?.outstandingBalance ?? 0),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'outstanding',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
          if (member.loan != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: AppColors.border,
                      valueColor: AlwaysStoppedAnimation(
                        progress >= 1.0
                            ? AppColors.accentGreen
                            : AppColors.primary,
                      ),
                      minHeight: 6,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(progress * 100).toInt()}%',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MemberSavingsCard extends StatelessWidget {
  final MemberSavingsItem member;

  const _MemberSavingsCard({required this.member});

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
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.accentGreen.withOpacity(0.1),
            child: Text(
              member.memberName.substring(0, 1).toUpperCase(),
              style: TextStyle(
                color: AppColors.accentGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.memberName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  member.groupRole,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.format(member.totalSavings),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.accentGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Row(
                children: [
                  if (member.qualifiesCircle1)
                    _QualifyBadge(
                      label: 'C1',
                      color: AppColors.primary,
                    ),
                  if (member.qualifiesCircle2) ...[
                    const SizedBox(width: 4),
                    _QualifyBadge(
                      label: 'C2',
                      color: AppColors.accentGreen,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QualifyBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _QualifyBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyMembersCard extends StatelessWidget {
  final String message;

  const _EmptyMembersCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textTertiary,
          ),
        ),
      ),
    );
  }
}