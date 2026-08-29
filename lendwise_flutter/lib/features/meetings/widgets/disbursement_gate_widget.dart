import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';

class DisbursementGateWidget extends StatelessWidget {
  final bool allowed;
  final int savedCount;
  final int totalCount;
  final List<String> pendingNames;

  const DisbursementGateWidget({
    super.key,
    required this.allowed,
    required this.savedCount,
    required this.totalCount,
    required this.pendingNames,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalCount > 0 ? savedCount / totalCount : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: allowed
            ? AppColors.accentGreen.withOpacity(0.06)
            : AppColors.accentRed.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: allowed
              ? AppColors.accentGreen.withOpacity(0.3)
              : AppColors.accentRed.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ───────────────────────────────────────────
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: allowed
                      ? AppColors.accentGreen.withOpacity(0.12)
                      : AppColors.accentRed.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  allowed
                      ? Iconsax.unlock
                      : Iconsax.lock,
                  color: allowed
                      ? AppColors.accentGreen
                      : AppColors.accentRed,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      allowed
                          ? 'Disbursement Allowed'
                          : 'Disbursement Blocked',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(
                        color: allowed
                            ? AppColors.accentGreen
                            : AppColors.accentRed,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      allowed
                          ? 'All $totalCount members have saved today'
                          : '$savedCount of $totalCount members have saved',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: allowed
                            ? AppColors.accentGreen
                            : AppColors.accentRed.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // ── Progress Bar ──────────────────────────────────────
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value:         progress,
              backgroundColor: allowed
                  ? AppColors.accentGreen.withOpacity(0.15)
                  : AppColors.accentRed.withOpacity(0.15),
              valueColor: AlwaysStoppedAnimation(
                allowed ? AppColors.accentGreen : AppColors.accentOrange,
              ),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$savedCount saved',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.accentGreen,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${totalCount - savedCount} pending',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.accentRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          // ── Pending Members ───────────────────────────────────
          if (!allowed && pendingNames.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Waiting for:',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: pendingNames.map((name) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentRed.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.accentRed.withOpacity(0.2),
                        ),
                      ),
                      child: Text(
                        name,
                        style: const TextStyle(
                          color: AppColors.accentRed,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    )).toList(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}