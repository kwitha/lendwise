import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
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
import '../providers/loans_provider.dart';
import '../widgets/payment_schedule_widget.dart';
import '../widgets/approval_chain_widget.dart';

class LoanDetailScreen extends ConsumerWidget {
  final int groupId;
  final int loanId;

  const LoanDetailScreen({
    super.key,
    required this.groupId,
    required this.loanId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user   = ref.watch(currentUserProvider);
    final detail = ref.watch(loanDetailProvider(
      (groupId: groupId, loanId: loanId),
    ));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: detail.when(
        loading: () => const Scaffold(
          body: Center(child: LoadingWidget()),
        ),
        error: (e, _) => Scaffold(
          appBar: AppBar(title: const Text('Loan')),
          body: EmptyWidget(
            title:    'Failed to load loan',
            subtitle: e.toString(),
            icon:     Iconsax.warning_2,
          ),
        ),
        data: (data) => _LoanDetailContent(
          data:    data,
          groupId: groupId,
          loanId:  loanId,
          user:    user,
          ref:     ref,
        ),
      ),
    );
  }
}

class _LoanDetailContent extends StatelessWidget {
  final LoanDetailData data;
  final int groupId;
  final int loanId;
  final dynamic user;
  final WidgetRef ref;

  const _LoanDetailContent({
    required this.data,
    required this.groupId,
    required this.loanId,
    required this.user,
    required this.ref,
  });

  bool get canViewFull  => user?.role.canAccessTreasurerPage ?? false;
  bool get canDisburse  => user?.role == UserRole.admin;
  bool get canApprove   => true; // everyone can approve/reject

  @override
  Widget build(BuildContext context) {
    final loan     = data.loan;
    final progress = loan.repaymentProgress;

    return CustomScrollView(
      slivers: [

        // ── App Bar ───────────────────────────────────────────
        SliverAppBar(
          pinned: true,
          expandedHeight: 200,
          backgroundColor: _statusColor(loan.status),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => context.pop(),
          ),
          title: Text(
            loan.applicationNumber,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            if (canDisburse && loan.status == 'approved')
              TextButton(
                onPressed: () => _showDisburseDialog(context),
                child: const Text(
                  'Disburse',
                  style: TextStyle(
                    color:      Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _statusColor(loan.status),
                    _statusColor(loan.status).withOpacity(0.7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        loan.memberName,
                        style: const TextStyle(
                          color:      Colors.white,
                          fontSize:   20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      StatusBadge(status: loan.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Circle ${loan.circle} • '
                    '${loan.durationWeeks} weeks • '
                    '${loan.interestRate.toInt()}% interest',
                    style: const TextStyle(
                      color:    Colors.white70,
                      fontSize: 13,
                    ),
                  ),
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

                // ── Main Loan Card ─────────────────────────────
                _LoanAmountCard(
                  loan:     loan,
                  progress: progress,
                ),
                const SizedBox(height: 20),

                // ── My Approval Action ─────────────────────────
                if (data.approvalStatus != null &&
                    loan.status == 'pending') ...[
                  _MyApprovalAction(
                    approvalStatus: data.approvalStatus!,
                    groupId:        groupId,
                    loanId:         loanId,
                    user:           user,
                    ref:            ref,
                  ),
                  const SizedBox(height: 20),
                ],

                // ── Approval Chain ─────────────────────────────
                if (canViewFull && data.approvalStatus != null) ...[
                  ApprovalChainWidget(
                    approval: data.approvalStatus!,
                  ),
                  const SizedBox(height: 20),
                ],

                // ── Loan Info ──────────────────────────────────
                _LoanInfoSection(loan: loan),
                const SizedBox(height: 20),

                // ── Payment Schedule ───────────────────────────
                if (data.paymentSchedule.isNotEmpty) ...[
                  PaymentScheduleWidget(
                    schedule:          data.paymentSchedule,
                    weeklyInstallment: loan.weeklyInstallment,
                  ),
                  const SizedBox(height: 20),
                ],

                // ── Rejection Info ─────────────────────────────
                if (loan.status == 'rejected' &&
                    loan.rejectionReason != null) ...[
                  _RejectionCard(reason: loan.rejectionReason!),
                  const SizedBox(height: 20),
                ],

                // ── Expired Loan Reapply ───────────────────────
                if (loan.status == 'expired') ...[
                  _ExpiredCard(
                    groupId: groupId,
                    loanId:  loanId,
                    ref:     ref,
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

  Color _statusColor(String status) => switch (status) {
    'active'    => AppColors.primary,
    'completed' => AppColors.accentGreen,
    'pending'   => AppColors.accentOrange,
    'approved'  => AppColors.accent,
    'rejected'  => AppColors.accentRed,
    'expired'   => AppColors.textTertiary,
    _           => AppColors.primary,
  };

  void _showDisburseDialog(BuildContext context) {
    final refCtrl = TextEditingController();

    showModalBottomSheet(
      context:          context,
      isScrollControlled: true,
      backgroundColor:  Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        decoration: const BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize:       MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width:  40,
                  height: 4,
                  decoration: BoxDecoration(
                    color:        AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Disburse Loan',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Enter the M-Pesa transaction reference '
                'after sending ${CurrencyFormatter.format(data.loan.amount)} '
                'to ${data.loan.memberName}.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller:   refCtrl,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'[A-Za-z0-9]'),
                  ),
                ],
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'M-Pesa Reference',
                  hintText:  'e.g. QAB1234XYZ',
                  prefixIcon: Icon(
                    Iconsax.mobile,
                    color: AppColors.textTertiary,
                  ),
                  filled:    true,
                  fillColor: AppColors.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                label:     'Confirm Disbursement',
                icon:      Iconsax.money_send,
                onPressed: () async {
                  if (refCtrl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:         Text('M-Pesa reference required'),
                        backgroundColor: AppColors.accentRed,
                      ),
                    );
                    return;
                  }

                  Navigator.pop(context);
                  final success = await ref
                      .read(loanActionsProvider.notifier)
                      .disburseLoan(
                        groupId:        groupId,
                        loanId:         loanId,
                        mpesaReference: refCtrl.text.trim(),
                      );

                  if (context.mounted) {
                    if (success) {
                      toastification.show(
                        context: context,
                        type:    ToastificationType.success,
                        title:   const Text('Loan disbursed successfully'),
                        autoCloseDuration: const Duration(seconds: 3),
                      );
                      ref.refresh(loanDetailProvider(
                        (groupId: groupId, loanId: loanId),
                      ));
                    } else {
                      final error =
                          ref.read(loanActionsProvider).error;
                      toastification.show(
                        context: context,
                        type:    ToastificationType.error,
                        title:   Text(error ?? 'Disbursement failed'),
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

class _LoanAmountCard extends StatelessWidget {
  final LoanFullDetail loan;
  final double progress;

  const _LoanAmountCard({
    required this.loan,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color:  AppColors.primary.withOpacity(0.3),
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
                'Loan Amount',
                style: const TextStyle(
                  color:    Colors.white70,
                  fontSize: 13,
                ),
              ),
              Text(
                'Circle ${loan.circle}',
                style: const TextStyle(
                  color:      Colors.white,
                  fontSize:   12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            CurrencyFormatter.format(loan.amount),
            style: const TextStyle(
              color:      Colors.white,
              fontSize:   28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CardStat(
                label: 'Total Repayable',
                value: CurrencyFormatter.format(loan.totalRepayable),
              ),
              _CardStat(
                label: 'Weekly Due',
                value: CurrencyFormatter.format(loan.weeklyInstallment),
                align: TextAlign.center,
              ),
              _CardStat(
                label: 'Outstanding',
                value: CurrencyFormatter.format(loan.outstandingBalance),
                align: TextAlign.end,
              ),
            ],
          ),
          if (loan.status == 'active') ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value:      progress,
                backgroundColor: Colors.white.withOpacity(0.2),
                valueColor: const AlwaysStoppedAnimation(Colors.white),
                minHeight:  8,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${(progress * 100).toInt()}% repaid',
                  style: const TextStyle(
                    color:    Colors.white70,
                    fontSize: 11,
                  ),
                ),
                if (loan.startDate != null && loan.endDate != null)
                  Text(
                    '${DateFormatter.formatShort(loan.startDate)} → '
                    '${DateFormatter.formatShort(loan.endDate)}',
                    style: const TextStyle(
                      color:    Colors.white70,
                      fontSize: 11,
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

class _CardStat extends StatelessWidget {
  final String label;
  final String value;
  final TextAlign align;

  const _CardStat({
    required this.label,
    required this.value,
    this.align = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: align == TextAlign.end
          ? CrossAxisAlignment.end
          : align == TextAlign.center
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color:      Colors.white,
            fontSize:   13,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color:    Colors.white60,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _MyApprovalAction extends StatelessWidget {
  final ApprovalStatusData approvalStatus;
  final int groupId;
  final int loanId;
  final dynamic user;
  final WidgetRef ref;

  const _MyApprovalAction({
    required this.approvalStatus,
    required this.groupId,
    required this.loanId,
    required this.user,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    // Find my approval row
    final myApproval = approvalStatus.approvers.firstWhere(
      (a) => a.approverName == user?.name,
      orElse: () => const ApproverItem(
        approverName: '',
        role:         '',
        status:       '',
      ),
    );

    if (myApproval.approverName.isEmpty) return const SizedBox.shrink();

    final isPending  = myApproval.status == 'pending';
    final isRejected = myApproval.status == 'rejected';
    final canUndo    = isRejected; // simplified — server checks 15min window

    if (!isPending && !canUndo) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: myApproval.status == 'approved'
              ? AppColors.accentGreen.withOpacity(0.08)
              : AppColors.accentRed.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: myApproval.status == 'approved'
                ? AppColors.accentGreen.withOpacity(0.3)
                : AppColors.accentRed.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            Icon(
              myApproval.status == 'approved'
                  ? Iconsax.tick_circle5
                  : Iconsax.close_circle,
              color: myApproval.status == 'approved'
                  ? AppColors.accentGreen
                  : AppColors.accentRed,
            ),
            const SizedBox(width: 10),
            Text(
              myApproval.status == 'approved'
                  ? 'You approved this loan'
                  : 'You rejected this loan',
              style: TextStyle(
                color: myApproval.status == 'approved'
                    ? AppColors.accentGreen
                    : AppColors.accentRed,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isPending
                ? 'Your Approval Required'
                : 'You Rejected This Loan',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            isPending
                ? 'As a group member, you are a guarantor. '
                  'Your approval is required before this loan can be disbursed.'
                : 'You can change your vote during the next meeting.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          if (isPending)
            Row(
              children: [
                Expanded(
                  child: _ApproveBtn(
                    label:   'Approve',
                    color:   AppColors.accentGreen,
                    icon:    Iconsax.tick_circle,
                    onTap:   () => _act(context, 'approved'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ApproveBtn(
                    label:   'Reject',
                    color:   AppColors.accentRed,
                    icon:    Iconsax.close_circle,
                    onTap:   () => _showRejectDialog(context),
                  ),
                ),
              ],
            )
          else if (canUndo)
            Row(
              children: [
                Expanded(
                  child: _ApproveBtn(
                    label: 'Undo Rejection',
                    color: AppColors.accentOrange,
                    icon:  Iconsax.refresh_circle,
                    onTap: () => _act(context, 'undo'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ApproveBtn(
                    label: 'Change Vote',
                    color: AppColors.accentGreen,
                    icon:  Iconsax.tick_circle,
                    onTap: () => _act(context, 'change_vote'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  void _act(BuildContext context, String action, {String? notes}) async {
    final success = await ref.read(loanActionsProvider.notifier).actOnLoan(
      groupId: groupId,
      loanId:  loanId,
      action:  action,
      notes:   notes,
    );

    if (context.mounted) {
      if (success) {
        final msg = switch (action) {
          'approved'    => 'Loan approved',
          'rejected'    => 'Loan rejected',
          'undo'        => 'Rejection undone',
          'change_vote' => 'Vote changed to approved',
          _             => 'Action completed',
        };
        toastification.show(
          context: context,
          type:    ToastificationType.success,
          title:   Text(msg),
          autoCloseDuration: const Duration(seconds: 3),
        );
        ref.refresh(loanDetailProvider(
          (groupId: groupId, loanId: loanId),
        ));
      } else {
        final error = ref.read(loanActionsProvider).error;
        toastification.show(
          context: context,
          type:    ToastificationType.error,
          title:   Text(error ?? 'Action failed'),
          autoCloseDuration: const Duration(seconds: 3),
        );
      }
    }
  }

  void _showRejectDialog(BuildContext context) {
    final notesCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Reject Loan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Please provide a reason for rejection. '
              'You have 15 minutes to undo this action.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              maxLines:   3,
              decoration: InputDecoration(
                hintText:  'Reason for rejection...',
                filled:    true,
                fillColor: AppColors.surfaceVariant,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentRed,
            ),
            onPressed: () {
              if (notesCtrl.text.trim().isEmpty) return;
              Navigator.pop(context);
              _act(context, 'rejected', notes: notesCtrl.text.trim());
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }
}

class _ApproveBtn extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _ApproveBtn({
    required this.label,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color:      color,
                fontWeight: FontWeight.w700,
                fontSize:   13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoanInfoSection extends StatelessWidget {
  final LoanFullDetail loan;

  const _LoanInfoSection({required this.loan});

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
            child: Text(
              'Loan Details',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const Divider(height: 1),
          _InfoRow(
            label: 'Application No.',
            value: loan.applicationNumber,
          ),
          const Divider(height: 1),
          _InfoRow(
            label: 'Interest Rate',
            value: '${loan.interestRate.toInt()}%',
          ),
          const Divider(height: 1),
          _InfoRow(
            label: 'Duration',
            value: '${loan.durationWeeks} weeks',
          ),
          if (loan.startDate != null) ...[
            const Divider(height: 1),
            _InfoRow(
              label: 'Start Date',
              value: DateFormatter.format(loan.startDate),
            ),
          ],
          if (loan.endDate != null) ...[
            const Divider(height: 1),
            _InfoRow(
              label: 'End Date',
              value: DateFormatter.format(loan.endDate),
            ),
          ],
          if (loan.mpesaReference != null) ...[
            const Divider(height: 1),
            _InfoRow(
              label: 'M-Pesa Ref.',
              value: loan.mpesaReference!,
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 14, vertical: 10,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RejectionCard extends StatelessWidget {
  final String reason;

  const _RejectionCard({required this.reason});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentRed.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.accentRed.withOpacity(0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Iconsax.close_circle,
            color: AppColors.accentRed,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Loan Rejected',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.accentRed,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reason,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.accentRed.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpiredCard extends StatelessWidget {
  final int groupId;
  final int loanId;
  final WidgetRef ref;

  const _ExpiredCard({
    required this.groupId,
    required this.loanId,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.textTertiary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.textTertiary.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Iconsax.timer_pause,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                'Loan Expired',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'The 24-hour disbursement window has passed. '
            'Please reapply at the next group meeting.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon:     const Icon(Iconsax.refresh_circle),
                  label:    const Text('Auto Reapply'),
                  onPressed: () async {
                    final success = await ref
                        .read(loanActionsProvider.notifier)
                        .reapplyLoan(
                          groupId:      groupId,
                          loanId:       loanId,
                          autoPopulate: true,
                        );
                    if (context.mounted && success) {
                      toastification.show(
                        context: context,
                        type:    ToastificationType.success,
                        title:   const Text('Loan reapplied'),
                        autoCloseDuration: const Duration(seconds: 3),
                      );
                      context.pop();
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  icon:  const Icon(Iconsax.edit),
                  label: const Text('New Application'),
                  onPressed: () => context.push(
                    '/groups/$groupId/loans/apply',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}