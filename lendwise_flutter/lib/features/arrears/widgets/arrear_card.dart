import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../providers/arrears_provider.dart';

class ArrearCard extends StatelessWidget {
  final ArrearModel arrear;
  final VoidCallback onTap;

  const ArrearCard({
    super.key,
    required this.arrear,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isOpen = arrear.isOpen;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isOpen
                ? AppColors.accentRed.withOpacity(0.4)
                : AppColors.accentGreen.withOpacity(0.3),
            width: isOpen ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isOpen
                  ? AppColors.accentRed.withOpacity(0.08)
                  : Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [

            // ── Header ──────────────────────────────────────────
            Row(
              children: [
                Container(
                  width:  46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: isOpen
                        ? AppColors.accentRed.withOpacity(0.1)
                        : AppColors.accentGreen.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    isOpen
                        ? Iconsax.warning_2
                        : Iconsax.tick_circle5,
                    color: isOpen
                        ? AppColors.accentRed
                        : AppColors.accentGreen,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        arrear.memberName,
                        style: Theme.of(context).textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${arrear.applicationNumber} • Circle ${arrear.circle}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _StatusChip(isOpen: isOpen),
                    const SizedBox(height: 4),
                    Text(
                      'Wk ${arrear.weekNumber}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(width: 6),
                Icon(
                  Iconsax.arrow_right_3,
                  size:  14,
                  color: AppColors.textTertiary,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ── Amounts Row ──────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 10,
              ),
              decoration: BoxDecoration(
                color:        AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _AmountStat(
                    label: 'Arrear',
                    value: CurrencyFormatter.format(arrear.arrearAmount),
                    color: AppColors.accentRed,
                  ),
                  _AmountStat(
                    label: 'Recovered',
                    value: CurrencyFormatter.format(arrear.amountRecovered),
                    color: AppColors.accentGreen,
                    align: TextAlign.center,
                  ),
                  _AmountStat(
                    label: 'Outstanding',
                    value: CurrencyFormatter.format(arrear.outstanding),
                    color: isOpen
                        ? AppColors.accentOrange
                        : AppColors.accentGreen,
                    align: TextAlign.end,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ── Bottom Row ───────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Recovery method chip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Iconsax.recovery_convert,
                        size:  11,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        arrear.recoveryMethodLabel,
                        style: TextStyle(
                          color:      AppColors.primary,
                          fontSize:   10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                // Due date
                Row(
                  children: [
                    Icon(
                      Iconsax.calendar,
                      size:  11,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'Due ${DateFormatter.formatShort(arrear.dueDate)}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final bool isOpen;

  const _StatusChip({required this.isOpen});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8, vertical: 3,
      ),
      decoration: BoxDecoration(
        color: isOpen
            ? AppColors.accentRed.withOpacity(0.1)
            : AppColors.accentGreen.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isOpen ? 'OPEN' : 'CLEARED',
        style: TextStyle(
          color:      isOpen ? AppColors.accentRed : AppColors.accentGreen,
          fontSize:   10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _AmountStat extends StatelessWidget {
  final String    label;
  final String    value;
  final Color     color;
  final TextAlign align;

  const _AmountStat({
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
            fontSize:   13,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          textAlign: align,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(fontSize: 10),
        ),
      ],
    );
  }
}
