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
import '../providers/group_detail_provider.dart';
import '../providers/groups_provider.dart';
import '../widgets/group_info_row.dart';

class GroupDetailScreen extends ConsumerWidget {
  final int groupId;

  const GroupDetailScreen({super.key, required this.groupId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user   = ref.watch(currentUserProvider);
    final detail = ref.watch(groupDetailProvider(groupId));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: detail.when(
        loading: () => const Scaffold(
          body: Center(child: LoadingWidget()),
        ),
        error: (e, _) => Scaffold(
          appBar: AppBar(title: const Text('Group')),
          body: EmptyWidget(
            title: 'Failed to load group',
            subtitle: e.toString(),
            icon: Iconsax.warning_2,
            action: ElevatedButton(
              onPressed: () => ref.refresh(groupDetailProvider(groupId)),
              child: const Text('Retry'),
            ),
          ),
        ),
        data: (data) => _GroupDetailContent(
          data:    data,
          groupId: groupId,
          user:    user,
          ref:     ref,
        ),
      ),
    );
  }
}

class _GroupDetailContent extends StatelessWidget {
  final GroupDetailData data;
  final int groupId;
  final dynamic user;
  final WidgetRef ref;

  const _GroupDetailContent({
    required this.data,
    required this.groupId,
    required this.user,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final group     = data.group;
    final summary   = data.summary;
    final canManage = user?.role == UserRole.admin ||
        user?.role == UserRole.loanOfficer;
    final canViewTreasurer = user?.role.canAccessTreasurerPage ?? false;

    return CustomScrollView(
      slivers: [

        // ── App Bar ───────────────────────────────────────────
        SliverAppBar(
          expandedHeight: 200,
          pinned: true,
          backgroundColor: AppColors.primary,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => context.pop(),
          ),
          actions: [
            if (canManage) ...[
              IconButton(
                icon: const Icon(Iconsax.edit, color: Colors.white),
                onPressed: () {},
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onSelected: (v) => _handleAction(context, v),
                itemBuilder: (_) => [
                  if (group.isTraining)
                    const PopupMenuItem(
                      value: 'activate',
                      child: ListTile(
                        leading: Icon(
                          Iconsax.tick_circle,
                          color: AppColors.accentGreen,
                        ),
                        title: Text('Activate Group'),
                      ),
                    ),
                  if (group.isActive && user?.role == UserRole.admin)
                    const PopupMenuItem(
                      value: 'suspend',
                      child: ListTile(
                        leading: Icon(
                          Iconsax.pause_circle,
                          color: AppColors.accentOrange,
                        ),
                        title: Text('Suspend Group'),
                      ),
                    ),
                  if (user?.role == UserRole.admin)
                    const PopupMenuItem(
                      value: 'dissolve',
                      child: ListTile(
                        leading: Icon(
                          Iconsax.close_circle,
                          color: AppColors.accentRed,
                        ),
                        title: Text('Dissolve Group'),
                      ),
                    ),
                ],
              ),
            ],
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
              ),
              padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      StatusBadge(status: group.status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Circle ${group.circleLevel} • '
                    'Meets ${_cap(group.meetingDay)}'
                    '${group.meetingTime != null ? ' at ${group.meetingTime}' : ''}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  if (group.hasArrears) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentRed.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Iconsax.warning_2,
                            size: 12,
                            color: Colors.white,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Group has arrears',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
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

                // ── Financial Summary ─────────────────────────
                if (canViewTreasurer && summary != null) ...[
                  _FinancialSummaryCard(summary: summary),
                  const SizedBox(height: 20),
                ],

                // ── Quick Actions ─────────────────────────────
                _QuickActionsRow(
                  groupId: groupId,
                  group:   group,
                  user:    user,
                ),
                const SizedBox(height: 20),

                // ── Group Info ────────────────────────────────
                _SectionCard(
                  title: 'Group Information',
                  child: Column(
                    children: [
                      GroupInfoRow(
                        icon:  Iconsax.people,
                        label: 'Group Name',
                        value: group.name,
                      ),
                      const Divider(height: 1),
                      GroupInfoRow(
                        icon:  Iconsax.calendar,
                        label: 'Meeting Day',
                        value: _cap(group.meetingDay),
                      ),
                      if (group.meetingTime != null) ...[
                        const Divider(height: 1),
                        GroupInfoRow(
                          icon:  Iconsax.clock,
                          label: 'Meeting Time',
                          value: group.meetingTime!,
                        ),
                      ],
                      if (group.meetingVenue != null) ...[
                        const Divider(height: 1),
                        GroupInfoRow(
                          icon:  Iconsax.location,
                          label: 'Venue',
                          value: group.meetingVenue!,
                        ),
                      ],
                      const Divider(height: 1),
                      GroupInfoRow(
                        icon:  Iconsax.medal_star,
                        label: 'Circle Level',
                        value: 'Circle ${group.circleLevel}',
                      ),
                      const Divider(height: 1),
                      GroupInfoRow(
                        icon:  Iconsax.calendar_1,
                        label: 'Formed',
                        value: DateFormatter.format(group.formedAt),
                      ),
                      if (group.trainingCompletedAt != null) ...[
                        const Divider(height: 1),
                        GroupInfoRow(
                          icon:  Iconsax.tick_circle,
                          label: 'Training Completed',
                          value: DateFormatter.format(
                              group.trainingCompletedAt),
                          valueColor: AppColors.accentGreen,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Training Status ───────────────────────────
                if (canManage) ...[
                  _TrainingStatusCard(sessions: data.trainingSessions),
                  const SizedBox(height: 20),
                ],

                // ── Recent Meetings ───────────────────────────
                _SectionCard(
                  title: 'Recent Meetings',
                  action: TextButton(
                    onPressed: () => context.push(
                      '/groups/$groupId/meetings',
                    ),
                    child: const Text('See all'),
                  ),
                  child: data.recentMeetings.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(
                            child: Text('No meetings yet'),
                          ),
                        )
                      : Column(
                          children: data.recentMeetings
                              .map((m) => _MeetingRow(meeting: m))
                              .toList(),
                        ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _handleAction(BuildContext context, String action) async {
    final actions = ref.read(groupActionsProvider.notifier);
    bool success  = false;

    switch (action) {
      case 'activate':
        final confirm = await _showConfirmDialog(
          context,
          title:   'Activate Group',
          message: 'Are you sure you want to activate this group?',
          color:   AppColors.accentGreen,
        );
        if (confirm == true) success = await actions.activateGroup(groupId);
        break;

      case 'suspend':
        final confirm = await _showConfirmDialog(
          context,
          title:   'Suspend Group',
          message: 'This will block all loan disbursements for this group.',
          color:   AppColors.accentOrange,
        );
        if (confirm == true) success = await actions.suspendGroup(groupId);
        break;

      case 'dissolve':
        final confirm = await _showConfirmDialog(
          context,
          title:   'Dissolve Group',
          message: 'This action is permanent and cannot be undone.',
          color:   AppColors.accentRed,
          confirmLabel: 'Dissolve',
        );
        if (confirm == true) success = await actions.dissolveGroup(groupId);
        if (success && context.mounted) context.pop();
        break;
    }

    if (success && context.mounted) {
      toastification.show(
        context: context,
        type:    ToastificationType.success,
        title:   const Text('Action completed successfully'),
        autoCloseDuration: const Duration(seconds: 3),
      );
    }
  }

  Future<bool?> _showConfirmDialog(
    BuildContext context, {
    required String title,
    required String message,
    required Color color,
    String confirmLabel = 'Confirm',
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  String _cap(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}

class _FinancialSummaryCard extends StatelessWidget {
  final Map<String, dynamic> summary;

  const _FinancialSummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.greenGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Financial Summary',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _FStat(
                label: 'Total Savings',
                value: CurrencyFormatter.formatShort(
                  double.parse(
                      summary['total_savings']?.toString() ?? '0'),
                ),
              ),
              _FStat(
                label: 'Active Loans',
                value: '${summary['active_loans'] ?? 0}',
              ),
              _FStat(
                label: 'Outstanding',
                value: CurrencyFormatter.formatShort(
                  double.parse(
                      summary['total_outstanding']?.toString() ?? '0'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FStat extends StatelessWidget {
  final String label;
  final String value;

  const _FStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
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
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  final int groupId;
  final dynamic group;
  final dynamic user;

  const _QuickActionsRow({
    required this.groupId,
    required this.group,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ActionBtn(
          label:  'Members',
          icon:   Iconsax.people,
          color:  AppColors.primary,
          onTap:  () => context.push('/groups/$groupId/members'),
        ),
        const SizedBox(width: 10),
        _ActionBtn(
          label:  'Meetings',
          icon:   Iconsax.calendar,
          color:  AppColors.accent,
          onTap:  () => context.push('/groups/$groupId/meetings'),
        ),
        const SizedBox(width: 10),
        _ActionBtn(
          label:  'Loans',
          icon:   Iconsax.money,
          color:  AppColors.accentGreen,
          onTap:  () => context.push('/groups/$groupId/loans'),
        ),
        const SizedBox(width: 10),
        _ActionBtn(
          label:  'Arrears',
          icon:   Iconsax.warning_2,
          color:  AppColors.accentRed,
          onTap:  ()=> context.push('/groups/$groupId/arrears'),
        ),
      ],
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? action;

  const _SectionCard({
    required this.title,
    required this.child,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (action != null) action!,
              ],
            ),
          ),
          const Divider(height: 1),
          child,
        ],
      ),
    );
  }
}

class _TrainingStatusCard extends StatelessWidget {
  final List<Map<String, dynamic>> sessions;

  const _TrainingStatusCard({required this.sessions});

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Training Status',
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: List.generate(3, (i) {
            final day      = i + 1;
            final session  = sessions.firstWhere(
              (s) => s['day_number'] == day,
              orElse: () => {},
            );
            final isDone   = session.isNotEmpty;
            final isDay3   = day == 3;
            final checklistDone = isDay3 &&
                isDone &&
                (session['checklist']?['leaders_elected'] == true) &&
                (session['checklist']?['meeting_day_set'] == true) &&
                (session['checklist']?['rules_explained'] == true) &&
                (session['checklist']?['products_explained'] == true);

            return Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isDone
                                ? (isDay3 && !checklistDone
                                    ? AppColors.accentOrange
                                    : AppColors.accentGreen)
                                : AppColors.surfaceVariant,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDone
                                  ? Colors.transparent
                                  : AppColors.border,
                            ),
                          ),
                          child: Icon(
                            isDone ? Iconsax.tick_circle5 : Iconsax.clock,
                            size: 18,
                            color: isDone
                                ? Colors.white
                                : AppColors.textTertiary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Day $day',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                            fontWeight: isDone
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: isDone
                                ? AppColors.accentGreen
                                : AppColors.textTertiary,
                          ),
                        ),
                        if (isDone && session['session_date'] != null)
                          Text(
                            DateFormatter.formatShort(
                                session['session_date']),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontSize: 9),
                          ),
                      ],
                    ),
                  ),
                  if (i < 2)
                    Expanded(
                      child: Container(
                        height: 2,
                        color: isDone
                            ? AppColors.accentGreen
                            : AppColors.border,
                      ),
                    ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _MeetingRow extends StatelessWidget {
  final Map<String, dynamic> meeting;

  const _MeetingRow({required this.meeting});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Text(
            '#${meeting['meeting_number']}',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      title: Text(
        DateFormatter.format(meeting['meeting_date']),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      subtitle: Text(
        'Savings: ${CurrencyFormatter.format(double.parse(meeting['total_savings_collected']?.toString() ?? '0'))}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: StatusBadge(status: meeting['status'] as String),
    );
  }
}