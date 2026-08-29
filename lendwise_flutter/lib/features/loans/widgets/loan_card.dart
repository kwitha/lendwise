import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/loans_provider.dart';

class LoanCard extends StatelessWidget {
  final MemberWithLoan member;
  final VoidCallback onTap;

  const LoanCard({
    super.key,
    required this.member,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final loan     = member.loan;
    final progress = loan.repaymentProgress;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────────
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primary.withOpacity(0.1),
                  child: Text(
                    member.memberName.substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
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
                        '${loan.applicationNumber} • Circle ${loan.circle}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                StatusBadge(status: loan.status),
                const SizedBox(width: 6),
                Icon(
                  Iconsax.arrow_right_3,
                  size: 14,
                  color: AppColors.textTertiary,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ── Amount Row ─────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _AmountInfo(
                  label: 'Loan Amount',
                  value: CurrencyFormatter.format(loan.amount),
                  color: AppColors.primary,
                ),
                _AmountInfo(
                  label: 'Outstanding',
                  value: CurrencyFormatter.format(loan.outstandingBalance),
                  color: AppColors.accentRed,
                  align: TextAlign.center,
                ),
                _AmountInfo(
                  label: 'Weekly Due',
                  value: CurrencyFormatter.format(loan.weeklyInstallment),
                  color: AppColors.accentGreen,
                  align: TextAlign.end,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ── Progress Bar ───────────────────────────────────
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Week ${loan.weeksCompleted} of ${loan.durationWeeks}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      '${(progress * 100).toInt()}% repaid',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.accentGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value:            progress,
                    backgroundColor:  AppColors.border,
                    valueColor:       AlwaysStoppedAnimation(
                      progress >= 1.0
                          ? AppColors.accentGreen
                          : AppColors.primary,
                    ),
                    minHeight: 6,
                  ),
                ),
              ],
            ),

            // ── Next Due ───────────────────────────────────────
            if (loan.nextDue != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentOrange.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.accentOrange.withOpacity(0.25),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Iconsax.calendar,
                          size: 12,
                          color: AppColors.accentOrange,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Next due: ${DateFormatter.formatShort(loan.nextDue!.dueDate)}',
                          style: TextStyle(
                            color: AppColors.accentOrange,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      CurrencyFormatter.format(loan.nextDue!.amountDue),
                      style: TextStyle(
                        color: AppColors.accentOrange,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AmountInfo extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final TextAlign align;

  const _AmountInfo({
    required this.label,
    required this.value,
    required this.color,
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
          textAlign: align,
          style: TextStyle(
            color:      color,
            fontSize:   14,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          textAlign: align,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}