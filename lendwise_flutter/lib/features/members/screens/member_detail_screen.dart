import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:toastification/toastification.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/enums/user_role.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/loading_widget.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/empty_widget.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../providers/members_provider.dart';
import '../widgets/member_avatar.dart';

class MemberDetailScreen extends ConsumerWidget {
  final int groupId;
  final int memberId;

  const MemberDetailScreen({
    super.key,
    required this.groupId,
    required this.memberId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user   = ref.watch(currentUserProvider);
    final detail = ref.watch(memberDetailProvider(
      (groupId: groupId, memberId: memberId),
    ));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: detail.when(
        loading: () => const Scaffold(
          body: Center(child: LoadingWidget()),
        ),
        error: (e, _) => Scaffold(
          appBar: AppBar(title: const Text('Member')),
          body: EmptyWidget(
            title: 'Failed to load member',
            subtitle: e.toString(),
            icon: Iconsax.warning_2,
          ),
        ),
        data: (data) => _MemberDetailContent(
          data:     data,
          groupId:  groupId,
          memberId: memberId,
          user:     user,
          ref:      ref,
        ),
      ),
    );
  }
}

class _MemberDetailContent extends StatelessWidget {
  final MemberDetailData data;
  final int groupId;
  final int memberId;
  final dynamic user;
  final WidgetRef ref;

  const _MemberDetailContent({
    required this.data,
    required this.groupId,
    required this.memberId,
    required this.user,
    required this.ref,
  });

  bool get canManage =>
      user?.role == UserRole.admin ||
      user?.role == UserRole.loanOfficer;

  bool get canViewFull =>
      user?.role.canAccessTreasurerPage ?? false;

  @override
  Widget build(BuildContext context) {
    final member = data.member;

    return CustomScrollView(
      slivers: [

        // ── App Bar ───────────────────────────────────────────
        SliverAppBar(
          expandedHeight: 220,
          pinned: true,
          backgroundColor: AppColors.primary,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => context.pop(),
          ),
          actions: [
            if (canManage)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onSelected: (v) => _handleAction(context, v, member),
                itemBuilder: (_) => [
                  if (member.status == 'pending')
                    const PopupMenuItem(
                      value: 'activate',
                      child: ListTile(
                        dense: true,
                        leading: Icon(
                          Iconsax.tick_circle,
                          color: AppColors.accentGreen,
                        ),
                        title: Text('Activate Member'),
                      ),
                    ),
                  if (member.status == 'active')
                    const PopupMenuItem(
                      value: 'suspend',
                      child: ListTile(
                        dense: true,
                        leading: Icon(
                          Iconsax.pause_circle,
                          color: AppColors.accentOrange,
                        ),
                        title: Text('Suspend Member'),
                      ),
                    ),
                  if (member.status == 'suspended')
                    const PopupMenuItem(
                      value: 'reinstate',
                      child: ListTile(
                        dense: true,
                        leading: Icon(
                          Iconsax.refresh_circle,
                          color: AppColors.accentGreen,
                        ),
                        title: Text('Reinstate Member'),
                      ),
                    ),
                  if (member.groupRole == 'member' &&
                      member.status == 'active')
                    const PopupMenuItem(
                      value: 'assign_role',
                      child: ListTile(
                        dense: true,
                        leading: Icon(
                          Iconsax.medal_star,
                          color: AppColors.primary,
                        ),
                        title: Text('Assign Leadership Role'),
                      ),
                    ),
                  if (canManage)
                    const PopupMenuItem(
                      value: 'withdraw',
                      child: ListTile(
                        dense: true,
                        leading: Icon(
                          Iconsax.logout,
                          color: AppColors.accentRed,
                        ),
                        title: Text('Initiate Withdrawal'),
                      ),
                    ),
                ],
              ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _roleColor(member.groupRole),
                    AppColors.primary,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),
                    MemberAvatar(
                      name:   member.name,
                      role:   member.groupRole,
                      radius: 40,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      member.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        StatusBadge(status: member.status),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _roleLabel(member.groupRole),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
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

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── Savings & Loan Cards ───────────────────────
                Row(
                  children: [
                    Expanded(
                      child: _MiniStatCard(
                        title: 'Total Savings',
                        value: CurrencyFormatter.format(
                            member.totalSavings),
                        icon:  Iconsax.wallet,
                        color: AppColors.accentGreen,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MiniStatCard(
                        title: 'Circle Level',
                        value: 'Circle ${member.currentCircle}',
                        icon:  Iconsax.medal_star,
                        color: AppColors.accentOrange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Qualification row
                _QualificationRow(member: member),
                const SizedBox(height: 20),

                // ── Active Loan ───────────────────────────────
                if (member.hasActiveLoan) ...[
                  _ActiveLoanCard(loan: member.activeLoans.first),
                  const SizedBox(height: 20),
                ],

                // ── Personal Info ─────────────────────────────
                if (canViewFull) ...[
                  _InfoSection(
                    title: 'Personal Information',
                    rows: [
                      _InfoRow(
                        label: 'Phone',
                        value: member.phone ?? '—',
                      ),
                      _InfoRow(
                        label: 'M-Pesa',
                        value: member.mpesaNumber ?? '—',
                      ),
                      _InfoRow(
                        label: 'Joined',
                        value: DateFormatter.format(member.joinedAt),
                      ),
                      _InfoRow(
                        label: 'Reg. Fee Paid',
                        value: member.registrationFeePaid == true
                            ? 'Yes (KES 500)'
                            : 'No',
                        valueColor: member.registrationFeePaid == true
                            ? AppColors.accentGreen
                            : AppColors.accentRed,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Business Info ──────────────────────────
                  _InfoSection(
                    title: 'Business Information',
                    rows: [
                      _InfoRow(
                        label: 'Business',
                        value: member.businessName ?? '—',
                      ),
                      _InfoRow(
                        label: 'Location',
                        value: member.businessLocation ?? '—',
                      ),
                      _InfoRow(
                        label: 'Permit No.',
                        value: member.businessPermitNumber ?? '—',
                      ),
                      _InfoRow(
                        label: 'Capital',
                        value: member.estimatedBusinessCapital != null
                            ? CurrencyFormatter.format(
                                member.estimatedBusinessCapital!)
                            : '—',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Collateral ────────────────────────────
                  _InfoSection(
                    title: 'Collateral & Home',
                    rows: [
                      _InfoRow(
                        label: 'Home Address',
                        value: member.homeAddress ?? '—',
                      ),
                      _InfoRow(
                        label: 'Collateral',
                        value: member.collateralDescription ?? '—',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],

                // ── Savings History ───────────────────────────
                _HistorySection(
                  title:    'Recent Savings',
                  icon:     Iconsax.wallet,
                  isEmpty:  data.savingsHistory.isEmpty,
                  emptyMsg: 'No savings recorded yet',
                  children: data.savingsHistory.take(5).map((s) =>
                    _SavingRow(saving: s),
                  ).toList(),
                ),
                const SizedBox(height: 16),

                // ── Loan History ──────────────────────────────
                _HistorySection(
                  title:    'Loan History',
                  icon:     Iconsax.money,
                  isEmpty:  data.loanHistory.isEmpty,
                  emptyMsg: 'No loans yet',
                  children: data.loanHistory.take(5).map((l) =>
                    _LoanHistoryRow(loan: l),
                  ).toList(),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color _roleColor(String role) => switch (role) {
    'chairperson' => AppColors.chairColor,
    'treasurer'   => AppColors.treasurerColor,
    'secretary'   => AppColors.secretaryColor,
    _             => AppColors.primary,
  };

  String _roleLabel(String role) => switch (role) {
    'chairperson' => 'Chairperson',
    'treasurer'   => 'Treasurer',
    'secretary'   => 'Secretary',
    _             => 'Member',
  };

  void _handleAction(
    BuildContext context,
    String action,
    MemberModel member,
  ) async {
    final actions = ref.read(memberActionsProvider.notifier);
    bool success  = false;

    switch (action) {
      case 'activate':
        success = await actions.activateMember(groupId, memberId);
        break;
      case 'suspend':
        success = await actions.suspendMember(groupId, memberId);
        break;
      case 'reinstate':
        success = await actions.reinstateMember(groupId, memberId);
        break;
      case 'assign_role':
        if (context.mounted) await _showAssignRoleDialog(context);
        return;
      case 'withdraw':
        break;
    }

    if (success && context.mounted) {
      toastification.show(
        context: context,
        type:    ToastificationType.success,
        title:   const Text('Action completed successfully'),
        autoCloseDuration: const Duration(seconds: 3),
      );
      ref.refresh(memberDetailProvider(
        (groupId: groupId, memberId: memberId),
      ));
    }
  }

  Future<void> _showAssignRoleDialog(BuildContext context) async {
    final roles = ['chairperson', 'treasurer', 'secretary', 'member'];
    String? selected;

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Assign Leadership Role'),
        content: StatefulBuilder(
          builder: (ctx, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: roles.map((role) => RadioListTile<String>(
              title: Text(_roleLabel(role)),
              value: role,
              groupValue: selected,
              onChanged: (v) => setState(() => selected = v),
              activeColor: AppColors.primary,
            )).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (selected != null) {
                Navigator.pop(context);
                final success = await ref
                    .read(memberActionsProvider.notifier)
                    .assignRole(groupId, memberId, selected!);
                if (success && context.mounted) {
                  toastification.show(
                    context: context,
                    type: ToastificationType.success,
                    title: const Text('Role assigned successfully'),
                    autoCloseDuration: const Duration(seconds: 3),
                  );
                  ref.refresh(memberDetailProvider(
                    (groupId: groupId, memberId: memberId),
                  ));
                }
              }
            },
            child: const Text('Assign'),
          ),
        ],
      ),
    );
  }
}

// ── Supporting Widgets ────────────────────────────────────────────

class _MiniStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MiniStatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                ),
              ),
              Text(
                value,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QualificationRow extends StatelessWidget {
  final MemberModel member;

  const _QualificationRow({required this.member});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _QualChip(
            label:     'Circle 1',
            qualifies: member.qualifiesC1,
            minSavings: 'Min KES 500',
          ),
          Container(width: 1, height: 30, color: AppColors.border),
          _QualChip(
            label:     'Circle 2',
            qualifies: member.qualifiesC2,
            minSavings: 'Min KES 600',
          ),
        ],
      ),
    );
  }
}

class _QualChip extends StatelessWidget {
  final String label;
  final bool qualifies;
  final String minSavings;

  const _QualChip({
    required this.label,
    required this.qualifies,
    required this.minSavings,
  });

  @override
  Widget build(BuildContext context) {
    final color = qualifies ? AppColors.accentGreen : AppColors.textTertiary;

    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              qualifies
                  ? Iconsax.tick_circle5
                  : Iconsax.close_circle,
              size: 16,
              color: color,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
        Text(
          qualifies ? 'Qualifies' : minSavings,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 10,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _ActiveLoanCard extends StatelessWidget {
  final ActiveLoanSummary loan;

  const _ActiveLoanCard({required this.loan});

  @override
  Widget build(BuildContext context) {
    final progress = (loan.outstandingBalance / loan.totalRepayable)
        .clamp(0.0, 1.0);
    final repaid   = 1 - progress;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Active Loan — Circle ${loan.circle}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              StatusBadge(status: loan.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            CurrencyFormatter.format(loan.outstandingBalance),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'outstanding of ${CurrencyFormatter.format(loan.totalRepayable)}',
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: repaid,
              backgroundColor: Colors.white.withOpacity(0.2),
              valueColor: const AlwaysStoppedAnimation(Colors.white),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(repaid * 100).toInt()}% repaid',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                ),
              ),
              if (loan.endDate != null)
                Text(
                  'Due ${DateFormatter.format(loan.endDate)}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final String title;
  final List<_InfoRow> rows;

  const _InfoSection({
    required this.title,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const Divider(height: 1),
          ...rows.map((row) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 100,
                      child: Text(
                        row.label,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        row.value,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: row.valueColor ?? AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (row != rows.last) const Divider(height: 1),
            ],
          )),
        ],
      ),
    );
  }
}

class _InfoRow {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
  });
}

class _HistorySection extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isEmpty;
  final String emptyMsg;
  final List<Widget> children;

  const _HistorySection({
    required this.title,
    required this.icon,
    required this.isEmpty,
    required this.emptyMsg,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Icon(icon, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      emptyMsg,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                )
              : Column(children: children),
        ],
      ),
    );
  }
}

class _SavingRow extends StatelessWidget {
  final Map<String, dynamic> saving;

  const _SavingRow({required this.saving});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.accentGreen.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Iconsax.wallet,
          size: 14,
          color: AppColors.accentGreen,
        ),
      ),
      title: Text(
        CurrencyFormatter.format(
          double.parse(saving['amount_saved']?.toString() ?? '0'),
        ),
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: AppColors.accentGreen,
        ),
      ),
      subtitle: Text(
        DateFormatter.format(saving['meeting_date']),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: Text(
        'Bal: ${CurrencyFormatter.format(double.parse(saving['running_balance']?.toString() ?? '0'))}',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LoanHistoryRow extends StatelessWidget {
  final Map<String, dynamic> loan;

  const _LoanHistoryRow({required this.loan});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Iconsax.money,
          size: 14,
          color: AppColors.primary,
        ),
      ),
      title: Text(
        '${CurrencyFormatter.format(double.parse(loan['amount']?.toString() ?? '0'))} • Circle ${loan['circle']}',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      subtitle: Text(
        loan['application_number'] as String? ?? '',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: StatusBadge(status: loan['status'] as String? ?? ''),
    );
  }
}