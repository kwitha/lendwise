import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../providers/loans_provider.dart';

class PaymentScheduleWidget extends StatelessWidget {
  final List<PaymentAdvice> schedule;
  final double weeklyInstallment;

  const PaymentScheduleWidget({
    super.key,
    required this.schedule,
    required this.weeklyInstallment,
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Payment Schedule',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${schedule.where((a) => a.isPaid).length}/'
                  '${schedule.length} paid',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.accentGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ...schedule.asMap().entries.map((entry) {
            final index  = entry.key;
            final advice = entry.value;
            final isLast = index == schedule.length - 1;

            return Column(
              children: [
                _AdviceRow(advice: advice),
                if (!isLast) const Divider(height: 1),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _AdviceRow extends StatelessWidget {
  final PaymentAdvice advice;

  const _AdviceRow({required this.advice});

  Color get _statusColor => switch (advice.status) {
    'paid'          => AppColors.accentGreen,
    'arrears'       => AppColors.accentRed,
    'partially_paid'=> AppColors.accentOrange,
    _               => AppColors.textTertiary,
  };

  IconData get _statusIcon => switch (advice.status) {
    'paid'          => Iconsax.tick_circle5,
    'arrears'       => Iconsax.warning_2,
    'partially_paid'=> Iconsax.minus_cirlce,
    _               => Iconsax.clock,
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // ── Week Badge ──────────────────────────────────────
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                'W${advice.weekNumber}',
                style: TextStyle(
                  color:      _statusColor,
                  fontWeight: FontWeight.w700,
                  fontSize:   12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // ── Info ────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormatter.format(advice.dueDate),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 13,
                  ),
                ),
                if (advice.isPaid && advice.paidAt != null)
                  Text(
                    'Paid ${DateFormatter.formatShort(advice.paidAt)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.accentGreen,
                    ),
                  )
                else if (advice.isArrears)
                  Text(
                    'Shortfall: ${CurrencyFormatter.format(advice.shortfall)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.accentRed,
                    ),
                  ),
              ],
            ),
          ),

          // ── Amount & Status ─────────────────────────────────
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.format(advice.amountDue),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 13,
                  color: _statusColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Icon(_statusIcon, size: 14, color: _statusColor),
            ],
          ),
        ],
      ),
    );
  }
}