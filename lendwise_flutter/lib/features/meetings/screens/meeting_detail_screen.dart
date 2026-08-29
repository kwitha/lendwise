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
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/empty_widget.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../providers/meetings_provider.dart';
import '../widgets/savings_tile.dart';
import '../widgets/disbursement_gate_widget.dart';

class MeetingDetailScreen extends ConsumerWidget {
  final int groupId;
  final int meetingId;

  const MeetingDetailScreen({
    super.key,
    required this.groupId,
    required this.meetingId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user   = ref.watch(currentUserProvider);
    final detail = ref.watch(meetingDetailProvider(
      (groupId: groupId, meetingId: meetingId),
    ));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: detail.when(
        loading: () => const Scaffold(
          body: Center(child: LoadingWidget()),
        ),
        error: (e, _) => Scaffold(
          appBar: AppBar(title: const Text('Meeting')),
          body: EmptyWidget(
            title:    'Failed to load meeting',
            subtitle: e.toString(),
            icon:     Iconsax.warning_2,
          ),
        ),
        data: (data) => _MeetingDetailContent(
          data:      data,
          groupId:   groupId,
          meetingId: meetingId,
          user:      user,
          ref:       ref,
        ),
      ),
    );
  }
}

class _MeetingDetailContent extends StatelessWidget {
  final MeetingDetailData data;
  final int groupId;
  final int meetingId;
  final dynamic user;
  final WidgetRef ref;

  const _MeetingDetailContent({
    required this.data,
    required this.groupId,
    required this.meetingId,
    required this.user,
    required this.ref,
  });

  bool get canRecord =>
      user?.role == UserRole.admin ||
      user?.role == UserRole.loanOfficer ||
      user?.role == UserRole.treasurer;

  bool get canClose =>
      user?.role == UserRole.admin ||
      user?.role == UserRole.loanOfficer;

  bool get canViewExpenses =>
      user?.role.canAccessTreasurerPage ?? false;

  @override
  Widget build(BuildContext context) {
    final meeting = data.meeting;

    return CustomScrollView(
      slivers: [
        // ── App Bar ───────────────────────────────────────────
        SliverAppBar(
          pinned: true,
          backgroundColor: meeting.isInProgress
              ? AppColors.accent
              : AppColors.primary,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => context.pop(),
          ),
          title: Text(
            'Meeting #${meeting.meetingNumber}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            if (meeting.isInProgress && canClose)
              TextButton(
                onPressed: () => _showCloseDialog(context),
                child: const Text(
                  'Close Meeting',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── Meeting Header Card ────────────────────────
                _MeetingHeaderCard(meeting: meeting),
                const SizedBox(height: 20),

                // ── Disbursement Gate ──────────────────────────
                if (meeting.isInProgress) ...[
                  DisbursementGateWidget(
                    allowed:      data.allMembersSaved,
                    savedCount:   data.savedMembers.length,
                    totalCount:   data.savings.length,
                    pendingNames: data.pendingMembers
                        .map((m) => m['name'] as String)
                        .toList(),
                  ),
                  const SizedBox(height: 20),
                ],

                // ── Savings Section ────────────────────────────
                _SectionHeader(
                  title: 'Savings',
                  icon:  Iconsax.wallet,
                  trailing: Text(
                    '${data.savedMembers.length}/${data.savings.length} saved',
                    style: TextStyle(
                      color: data.allMembersSaved
                          ? AppColors.accentGreen
                          : AppColors.accentOrange,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ...data.savings.map((saving) => SavingsTile(
                  saving:   saving,
                  canRecord: meeting.isInProgress && canRecord,
                  onRecord: (amount) async {
                    final success = await ref
                        .read(meetingActionsProvider.notifier)
                        .recordSaving(
                          groupId, meetingId, saving.memberId, amount,
                        );
                    if (!success && context.mounted) {
                      final error = ref
                          .read(meetingActionsProvider)
                          .error;
                      toastification.show(
                        context: context,
                        type:    ToastificationType.error,
                        title:   Text(error ?? 'Failed to record saving'),
                        autoCloseDuration: const Duration(seconds: 3),
                      );
                    }
                  },
                  onMarkAbsent: () async {
                    await ref
                        .read(meetingActionsProvider.notifier)
                        .markAbsent(groupId, meetingId, saving.memberId);
                  },
                )),
                const SizedBox(height: 20),

                // ── Quick Actions (in progress) ────────────────
                if (meeting.isInProgress) ...[
                  _QuickActionsRow(
                    groupId:   groupId,
                    meetingId: meetingId,
                    allowed:   data.allMembersSaved,
                    context:   context,
                  ),
                  const SizedBox(height: 20),
                ],

                // ── Repayments ─────────────────────────────────
                if (data.repayments.isNotEmpty || meeting.isInProgress) ...[
                  _SectionHeader(
                    title:    'Repayments',
                    icon:     Iconsax.money_recive,
                    trailing: Text(
                      CurrencyFormatter.format(
                          meeting.totalRepaymentsCollected),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (data.repayments.isEmpty)
                    _EmptySection(message: 'No repayments recorded')
                  else
                    ...data.repayments.map(
                      (r) => _RepaymentRow(repayment: r),
                    ),
                  const SizedBox(height: 20),
                ],

                // ── Expenses (treasurer roles) ─────────────────
                if (canViewExpenses) ...[
                  _SectionHeader(
                    title:    'Expenses',
                    icon:     Iconsax.receipt,
                    trailing: Text(
                      CurrencyFormatter.format(meeting.totalExpenses),
                      style: const TextStyle(
                        color: AppColors.accentOrange,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (data.expenses.isEmpty)
                    _EmptySection(message: 'No expenses recorded')
                  else
                    ...data.expenses.map(
                      (e) => _ExpenseRow(expense: e),
                    ),
                  const SizedBox(height: 20),
                ],

                // ── Minutes ────────────────────────────────────
                if (meeting.isCompleted && meeting.minutes != null) ...[
                  _SectionHeader(
                    title: 'Meeting Minutes',
                    icon:  Iconsax.document_text,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      meeting.minutes!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showCloseDialog(BuildContext context) {
    final minutesCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Close Meeting',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Record the meeting minutes before closing.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: minutesCtrl,
                maxLines:   5,
                decoration: InputDecoration(
                  hintText: 'Write meeting minutes here...',
                  filled:   true,
                  fillColor: AppColors.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                label:     'Close Meeting',
                icon:      Iconsax.tick_circle,
                onPressed: () async {
                  if (minutesCtrl.text.trim().length < 10) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please write at least 10 characters of minutes',
                        ),
                        backgroundColor: AppColors.accentRed,
                      ),
                    );
                    return;
                  }

                  Navigator.pop(context);
                  final success = await ref
                      .read(meetingActionsProvider.notifier)
                      .closeMeeting(
                        groupId,
                        meetingId,
                        minutesCtrl.text.trim(),
                      );

                  if (context.mounted) {
                    if (success) {
                      toastification.show(
                        context: context,
                        type: ToastificationType.success,
                        title: const Text('Meeting closed successfully'),
                        autoCloseDuration: const Duration(seconds: 3),
                      );
                      ref.refresh(meetingDetailProvider(
                        (groupId: groupId, meetingId: meetingId),
                      ));
                    } else {
                      final error =
                          ref.read(meetingActionsProvider).error;
                      toastification.show(
                        context: context,
                        type: ToastificationType.error,
                        title: Text(error ?? 'Failed to close meeting'),
                        autoCloseDuration: const Duration(seconds: 3),
                      );
                    }
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Supporting Widgets ────────────────────────────────────────────

class _MeetingHeaderCard extends StatelessWidget {
  final MeetingModel meeting;

  const _MeetingHeaderCard({required this.meeting});

  @override
  Widget build(BuildContext context) {
    final color = meeting.isInProgress
        ? AppColors.accent
        : meeting.isCompleted
            ? AppColors.accentGreen
            : AppColors.textTertiary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormatter.format(meeting.meetingDate),
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    DateFormatter.dayOfWeek(meeting.meetingDate),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              StatusBadge(status: meeting.status),
            ],
          ),
          if (meeting.isCompleted) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _HeaderStat(
                  label: 'Savings',
                  value: CurrencyFormatter.format(
                      meeting.totalSavingsCollected),
                  color: AppColors.accentGreen,
                ),
                _HeaderStat(
                  label: 'Repayments',
                  value: CurrencyFormatter.format(
                      meeting.totalRepaymentsCollected),
                  color: AppColors.primary,
                ),
                _HeaderStat(
                  label: 'Expenses',
                  value: CurrencyFormatter.format(meeting.totalExpenses),
                  color: AppColors.accentOrange,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _HeaderStat({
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
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 14,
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

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget? trailing;

  const _SectionHeader({
    required this.title,
    required this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppColors.textSecondary),
            const SizedBox(width: 6),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  final int groupId;
  final int meetingId;
  final bool allowed;
  final BuildContext context;

  const _QuickActionsRow({
    required this.groupId,
    required this.meetingId,
    required this.allowed,
    required this.context,
  });

  @override
  Widget build(BuildContext _) {
    return Row(
      children: [
        _ActionBtn(
          label:   'Loans',
          icon:    Iconsax.money,
          color:   allowed ? AppColors.primary : AppColors.textTertiary,
          enabled: allowed,
          onTap:   () => context.push('/groups/$groupId/loans'),
        ),
        const SizedBox(width: 10),
        _ActionBtn(
          label:   'Repayment',
          icon:    Iconsax.money_recive,
          color:   AppColors.accentGreen,
          enabled: true,
          onTap:   () => context.push(
            '/groups/$groupId/meetings/$meetingId/repayments',
          ),
        ),
        const SizedBox(width: 10),
        _ActionBtn(
          label:   'Expenses',
          icon:    Iconsax.receipt,
          color:   AppColors.accentOrange,
          enabled: true,
          onTap:   () => context.push(
            '/groups/$groupId/meetings/$meetingId/expenses',
          ),
        ),
      ],
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: enabled
                ? color.withOpacity(0.08)
                : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: enabled
                  ? color.withOpacity(0.25)
                  : AppColors.border,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: enabled ? color : AppColors.textTertiary,
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: enabled ? color : AppColors.textTertiary,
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

class _RepaymentRow extends StatelessWidget {
  final Map<String, dynamic> repayment;

  const _RepaymentRow({required this.repayment});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Iconsax.money_recive,
              size: 16,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  repayment['member_name'] as String? ?? '',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'Week ${repayment['week_number']} • '
                  '${repayment['payment_type']}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            CurrencyFormatter.format(
              double.parse(repayment['amount_paid']?.toString() ?? '0'),
            ),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  final Map<String, dynamic> expense;

  const _ExpenseRow({required this.expense});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.accentOrange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Iconsax.receipt,
              size: 16,
              color: AppColors.accentOrange,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense['description'] as String? ?? '',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'KES ${expense['per_member_share']} per member',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            CurrencyFormatter.format(
              double.parse(expense['total_amount']?.toString() ?? '0'),
            ),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.accentOrange,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  final String message;

  const _EmptySection({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textTertiary,
          ),
        ),
      ),
    );
  }
}