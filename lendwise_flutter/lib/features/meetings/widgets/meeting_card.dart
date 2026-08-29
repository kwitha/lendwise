import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/meetings_provider.dart';

class MeetingCard extends StatelessWidget {
  final MeetingModel meeting;
  final VoidCallback onTap;

  const MeetingCard({
    super.key,
    required this.meeting,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = meeting.isInProgress;
    final color    = isActive
        ? AppColors.accent
        : meeting.isCompleted
            ? AppColors.accentGreen
            : meeting.isCancelled
                ? AppColors.accentRed
                : AppColors.textTertiary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive
                ? AppColors.accent.withOpacity(0.4)
                : AppColors.border,
            width: isActive ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isActive
                  ? AppColors.accent.withOpacity(0.1)
                  : Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                // ── Meeting Number ────────────────────────────
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '#',
                        style: TextStyle(
                          color: color,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${meeting.meetingNumber}',
                        style: TextStyle(
                          color: color,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // ── Date & Info ───────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormatter.format(meeting.meetingDate),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meeting.isInProgress
                            ? 'Meeting in progress'
                            : meeting.isScheduled
                                ? 'Scheduled'
                                : 'Meeting ${meeting.meetingNumber}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: isActive ? AppColors.accent : null,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Status ────────────────────────────────────
                StatusBadge(status: meeting.status),
                const SizedBox(width: 6),
                Icon(
                  Iconsax.arrow_right_3,
                  size: 14,
                  color: AppColors.textTertiary,
                ),
              ],
            ),

            // ── Stats Row (completed only) ─────────────────────
            if (meeting.isCompleted) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _Stat(
                      icon:  Iconsax.wallet,
                      label: 'Savings',
                      value: CurrencyFormatter.formatShort(
                          meeting.totalSavingsCollected),
                      color: AppColors.accentGreen,
                    ),
                    _Stat(
                      icon:  Iconsax.money_recive,
                      label: 'Repayments',
                      value: CurrencyFormatter.formatShort(
                          meeting.totalRepaymentsCollected),
                      color: AppColors.primary,
                    ),
                    _Stat(
                      icon:  Iconsax.receipt,
                      label: 'Expenses',
                      value: CurrencyFormatter.formatShort(
                          meeting.totalExpenses),
                      color: AppColors.accentOrange,
                    ),
                    _Stat(
                      icon:  meeting.disbursementAllowed
                          ? Iconsax.tick_circle
                          : Iconsax.close_circle,
                      label: 'Disburse',
                      value: meeting.disbursementAllowed ? 'Yes' : 'No',
                      color: meeting.disbursementAllowed
                          ? AppColors.accentGreen
                          : AppColors.accentRed,
                    ),
                  ],
                ),
              ),
            ],

            // ── In Progress Indicator ──────────────────────────
            if (meeting.isInProgress) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Iconsax.timer_1,
                      size: 14,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Meeting is in progress — tap to manage',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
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

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _Stat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
            Text(
              value,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 9,
          ),
        ),
      ],
    );
  }
}