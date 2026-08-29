import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../providers/loans_provider.dart';

class ApprovalChainWidget extends StatelessWidget {
  final ApprovalStatusData approval;
  final int? myApprovalIndex;

  const ApprovalChainWidget({
    super.key,
    required this.approval,
    this.myApprovalIndex,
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
          // ── Summary ───────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Approval Progress',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    _ApprovalBadge(
                      approved: approval.approved,
                      total:    approval.totalApprovers,
                      blocked:  approval.isBlocked,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: approval.totalApprovers > 0
                        ? approval.approved / approval.totalApprovers
                        : 0,
                    backgroundColor: AppColors.border,
                    valueColor: AlwaysStoppedAnimation(
                      approval.isBlocked
                          ? AppColors.accentRed
                          : approval.fullyApproved
                              ? AppColors.accentGreen
                              : AppColors.primary,
                    ),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CountChip(
                      label: 'Approved',
                      count: approval.approved,
                      color: AppColors.accentGreen,
                    ),
                    _CountChip(
                      label: 'Pending',
                      count: approval.pending,
                      color: AppColors.accentOrange,
                    ),
                    _CountChip(
                      label: 'Rejected',
                      count: approval.rejected,
                      color: AppColors.accentRed,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // ── Approver List ─────────────────────────────────
          ...approval.approvers.asMap().entries.map((entry) {
            final index    = entry.key;
            final approver = entry.value;
            final isLast   = index == approval.approvers.length - 1;

            return Column(
              children: [
                _ApproverRow(
                  approver:   approver,
                  isMyRow:    index == myApprovalIndex,
                ),
                if (!isLast) const Divider(height: 1),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _ApproverRow extends StatelessWidget {
  final ApproverItem approver;
  final bool isMyRow;

  const _ApproverRow({
    required this.approver,
    this.isMyRow = false,
  });

  Color get _statusColor => switch (approver.status) {
    'approved' => AppColors.accentGreen,
    'rejected' => AppColors.accentRed,
    _          => AppColors.textTertiary,
  };

  IconData get _statusIcon => switch (approver.status) {
    'approved' => Iconsax.tick_circle5,
    'rejected' => Iconsax.close_circle,
    _          => Iconsax.clock,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isMyRow
          ? AppColors.primary.withOpacity(0.04)
          : Colors.transparent,
      padding: const EdgeInsets.symmetric(
        horizontal: 14, vertical: 10,
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _statusColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                approver.approverName.substring(0, 1).toUpperCase(),
                style: TextStyle(
                  color:      _statusColor,
                  fontWeight: FontWeight.w700,
                  fontSize:   14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      approver.approverName,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontSize: 13),
                    ),
                    if (isMyRow) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'You',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  _roleLabel(approver.role),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (approver.notes != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Note: ${approver.notes}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.accentRed,
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Status
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Icon(_statusIcon, size: 18, color: _statusColor),
              if (approver.actedAt != null)
                Text(
                  DateFormatter.timeAgo(approver.actedAt),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 9,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _roleLabel(String role) => switch (role) {
    'admin'       => 'Admin',
    'loan_officer'=> 'Loan Officer',
    'chairperson' => 'Chairperson',
    'treasurer'   => 'Treasurer',
    'secretary'   => 'Secretary',
    _             => 'Member (Guarantor)',
  };
}

class _ApprovalBadge extends StatelessWidget {
  final int approved;
  final int total;
  final bool blocked;

  const _ApprovalBadge({
    required this.approved,
    required this.total,
    required this.blocked,
  });

  @override
  Widget build(BuildContext context) {
    final color = blocked
        ? AppColors.accentRed
        : approved == total
            ? AppColors.accentGreen
            : AppColors.accentOrange;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        blocked ? 'Blocked' : '$approved/$total Approved',
        style: TextStyle(
          color:      color,
          fontWeight: FontWeight.w700,
          fontSize:   11,
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _CountChip({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
            color:      color,
            fontWeight: FontWeight.w800,
            fontSize:   18,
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