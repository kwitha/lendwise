import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/members_provider.dart';
import 'member_avatar.dart';

class MemberCard extends StatelessWidget {
  final MemberModel member;
  final VoidCallback onTap;
  final bool showSavings;

  const MemberCard({
    super.key,
    required this.member,
    required this.onTap,
    this.showSavings = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: member.status == 'suspended'
                ? AppColors.accentRed.withOpacity(0.3)
                : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                // ── Avatar ────────────────────────────────────────
                MemberAvatar(
                  name: member.name,
                  role: member.groupRole,
                ),
                const SizedBox(width: 12),

                // ── Info ──────────────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        member.name,
                        style:
                            Theme.of(context).textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        member.businessName ?? 'No business set',
                        style:
                            Theme.of(context).textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // ── Status & Role ─────────────────────────────────
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StatusBadge(status: member.status),
                    const SizedBox(height: 4),
                    _RoleBadge(role: member.groupRole),
                  ],
                ),
                const SizedBox(width: 4),
                Icon(
                  Iconsax.arrow_right_3,
                  size: 14,
                  color: AppColors.textTertiary,
                ),
              ],
            ),

            // ── Bottom Row ────────────────────────────────────────
            if (showSavings) ...[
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
                    // Savings
                    _BottomStat(
                      icon:  Iconsax.wallet,
                      label: 'Savings',
                      value: CurrencyFormatter.format(member.totalSavings),
                      color: AppColors.accentGreen,
                    ),

                    // Active Loan
                    _BottomStat(
                      icon:  Iconsax.money,
                      label: member.hasActiveLoan ? 'Loan' : 'No Loan',
                      value: member.hasActiveLoan
                          ? CurrencyFormatter.format(
                              member.activeLoans.first.outstandingBalance)
                          : '—',
                      color: member.hasActiveLoan
                          ? AppColors.primary
                          : AppColors.textTertiary,
                    ),

                    // Circle
                    _BottomStat(
                      icon:  Iconsax.medal_star,
                      label: 'Circle',
                      value: 'C${member.currentCircle}',
                      color: AppColors.accentOrange,
                    ),

                    // Qualification
                    _BottomStat(
                      icon: member.qualifiesC1
                          ? Iconsax.tick_circle
                          : Iconsax.close_circle,
                      label: 'Qualifies',
                      value: member.qualifiesC1
                          ? (member.qualifiesC2 ? 'C1+C2' : 'C1')
                          : 'No',
                      color: member.qualifiesC1
                          ? AppColors.accentGreen
                          : AppColors.accentRed,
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

class _RoleBadge extends StatelessWidget {
  final String role;

  const _RoleBadge({required this.role});

  Color get _color => switch (role) {
    'chairperson' => AppColors.chairColor,
    'treasurer'   => AppColors.treasurerColor,
    'secretary'   => AppColors.secretaryColor,
    _             => AppColors.memberColor,
  };

  String get _label => switch (role) {
    'chairperson' => 'Chair',
    'treasurer'   => 'Treasurer',
    'secretary'   => 'Secretary',
    _             => 'Member',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        _label,
        style: TextStyle(
          color: _color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _BottomStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _BottomStat({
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