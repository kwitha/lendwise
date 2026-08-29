import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/enums/user_role.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/loading_widget.dart';
import '../../../shared/widgets/empty_widget.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../providers/loans_provider.dart';
import '../widgets/loan_card.dart';

class LoansListScreen extends ConsumerStatefulWidget {
  final int groupId;

  const LoansListScreen({super.key, required this.groupId});

  @override
  ConsumerState<LoansListScreen> createState() => _LoansListScreenState();
}

class _LoansListScreenState extends ConsumerState<LoansListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user  = ref.watch(currentUserProvider);
    final loans = ref.watch(loansProvider(widget.groupId));
    final canApply = user != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Loans'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (canApply)
            IconButton(
              icon: const Icon(Iconsax.add_circle, color: Colors.white),
              onPressed: () => context.push(
                '/groups/${widget.groupId}/loans/apply',
              ),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          tabs: const [
            Tab(text: 'With Loans'),
            Tab(text: 'Available'),
          ],
        ),
      ),
      body: loans.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(20),
          child: ShimmerList(count: 5, itemHeight: 160),
        ),
        error: (e, _) => EmptyWidget(
          title:    'Failed to load loans',
          subtitle: e.toString(),
          icon:     Iconsax.warning_2,
          action: ElevatedButton(
            onPressed: () => ref.refresh(loansProvider(widget.groupId)),
            child: const Text('Retry'),
          ),
        ),
        data: (data) => Column(
          children: [
            // ── Financial Banner ──────────────────────────────
            if (data.financialSummary != null &&
                (user?.role.canAccessTreasurerPage ?? false))
              _FinancialBanner(summary: data.financialSummary!),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Members WITH loans
                  _WithLoansList(
                    members: data.membersWithLoans,
                    groupId: widget.groupId,
                  ),

                  // Members WITHOUT loans
                  _WithoutLoansList(
                    members:     data.membersWithoutLoans,
                    groupId:     widget.groupId,
                    currentUser: user,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FinancialBanner extends StatelessWidget {
  final Map<String, dynamic> summary;

  const _FinancialBanner({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: AppColors.primary.withOpacity(0.04),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _BannerStat(
            label: 'Outstanding',
            value: CurrencyFormatter.formatShort(
              double.parse(
                  summary['total_outstanding']?.toString() ?? '0'),
            ),
            color: AppColors.accentRed,
          ),
          _BannerStat(
            label: 'Disbursed',
            value: CurrencyFormatter.formatShort(
              double.parse(
                  summary['total_disbursed']?.toString() ?? '0'),
            ),
            color: AppColors.primary,
          ),
          _BannerStat(
            label: 'Collected',
            value: CurrencyFormatter.formatShort(
              double.parse(
                  summary['total_collected']?.toString() ?? '0'),
            ),
            color: AppColors.accentGreen,
          ),
        ],
      ),
    );
  }
}

class _BannerStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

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
            fontSize:   15,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _WithLoansList extends ConsumerWidget {
  final List<MemberWithLoan> members;
  final int groupId;

  const _WithLoansList({
    required this.members,
    required this.groupId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (members.isEmpty) {
      return const EmptyWidget(
        title: 'No active loans',
        subtitle: 'No members currently have a running loan',
        icon: Iconsax.money,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => ref.refresh(loansProvider(groupId).future),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: members.length,
        itemBuilder: (_, i) => LoanCard(
          member: members[i],
          onTap:  () => context.push(
            '/groups/$groupId/loans/${members[i].loan.id}',
          ),
        ),
      ),
    );
  }
}

class _WithoutLoansList extends ConsumerWidget {
  final List<MemberWithoutLoan> members;
  final int groupId;
  final dynamic currentUser;

  const _WithoutLoansList({
    required this.members,
    required this.groupId,
    required this.currentUser,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (members.isEmpty) {
      return const EmptyWidget(
        title: 'All members have active loans',
        icon: Iconsax.tick_circle,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => ref.refresh(loansProvider(groupId).future),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: members.length,
        itemBuilder: (_, i) {
          final member = members[i];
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
                  backgroundColor:
                      AppColors.accentGreen.withOpacity(0.1),
                  child: Text(
                    member.memberName.substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      color:      AppColors.accentGreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        member.memberName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'Savings: ${CurrencyFormatter.format(member.totalSavings)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (member.qualifiesCircle1)
                      _QBadge(
                        label: 'C${member.currentCircle} Ready',
                        color: AppColors.accentGreen,
                      )
                    else
                      _QBadge(
                        label: 'Not Qualified',
                        color: AppColors.textTertiary,
                      ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: () => context.push(
                        '/groups/$groupId/loans/apply?memberId=${member.memberId}',
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: member.qualifiesCircle1
                              ? AppColors.primary
                              : AppColors.border,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Apply',
                          style: TextStyle(
                            color: member.qualifiesCircle1
                                ? Colors.white
                                : AppColors.textTertiary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _QBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color:      color,
          fontSize:   10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}