import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../providers/notifications_provider.dart';

class NotificationTile extends StatelessWidget {
  final NotificationItem notification;

  const NotificationTile({
    super.key,
    required this.notification,
  });

  Color get _typeColor => switch (notification.type) {
    'loan_disbursed'       => AppColors.accentGreen,
    'loan_approved'        => AppColors.accentGreen,
    'loan_rejected'        => AppColors.accentRed,
    'repayment_due'        => AppColors.accentOrange,
    'repayment_received'   => AppColors.accentGreen,
    'arrears_recorded'     => AppColors.accentRed,
    'arrears_cleared'      => AppColors.accentGreen,
    'withdrawal_approved'  => AppColors.primary,
    'withdrawal_completed' => AppColors.accentGreen,
    'meeting_reminder'     => AppColors.accent,
    _                      => AppColors.textSecondary,
  };

  IconData get _typeIcon => switch (notification.type) {
    'loan_disbursed'       => Iconsax.money_send,
    'loan_approved'        => Iconsax.tick_circle,
    'loan_rejected'        => Iconsax.close_circle,
    'repayment_due'        => Iconsax.calendar,
    'repayment_received'   => Iconsax.money_recive,
    'arrears_recorded'     => Iconsax.warning_2,
    'arrears_cleared'      => Iconsax.tick_circle5,
    'withdrawal_approved'  => Iconsax.logout,
    'withdrawal_completed' => Iconsax.wallet_check,
    'meeting_reminder'     => Iconsax.timer_1,
    _                      => Iconsax.notification,
  };

  Color get _statusColor => switch (notification.status) {
    'sent'    => AppColors.accentGreen,
    'failed'  => AppColors.accentRed,
    _         => AppColors.accentOrange,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: notification.isPending
            ? AppColors.accentOrange.withOpacity(0.04)
            : notification.isFailed
                ? AppColors.accentRed.withOpacity(0.04)
                : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: notification.isFailed
              ? AppColors.accentRed.withOpacity(0.2)
              : AppColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // ── Icon ───────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color:        _typeColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_typeIcon, color: _typeColor, size: 18),
          ),
          const SizedBox(width: 12),

          // ── Content ─────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      notification.typeLabel,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontSize: 13),
                    ),
                    _StatusBadge(status: notification.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  notification.message,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    height: 1.5,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Channel chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            notification.channel == 'sms'
                                ? Iconsax.mobile
                                : notification.channel == 'email'
                                    ? Iconsax.sms
                                    : Iconsax.message,
                            size:  10,
                            color: AppColors.textTertiary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            notification.channel.toUpperCase(),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontSize: 9),
                          ),
                        ],
                      ),
                    ),

                    // Time
                    Text(
                      DateFormatter.timeAgo(
                        notification.sentAt ?? notification.createdAt,
                      ),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'sent'    => AppColors.accentGreen,
      'failed'  => AppColors.accentRed,
      _         => AppColors.accentOrange,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color:      color,
          fontSize:   9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}