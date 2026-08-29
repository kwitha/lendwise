import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final double fontSize;

  const StatusBadge({
    super.key,
    required this.status,
    this.fontSize = 11,
  });

  Color get _color => switch (status.toLowerCase()) {
    'active'    => AppColors.statusActive,
    'completed' => AppColors.statusCompleted,
    'pending'   => AppColors.statusPending,
    'approved'  => AppColors.statusActive,
    'rejected'  => AppColors.statusRejected,
    'suspended' => AppColors.statusSuspended,
    'training'  => AppColors.statusTraining,
    'expired'   => AppColors.statusExpired,
    'defaulted' => AppColors.statusRejected,
    'arrears'   => AppColors.accentRed,
    'cleared'   => AppColors.statusActive,
    'open'      => AppColors.accentRed,
    _           => AppColors.textTertiary,
  };

  String get _label => status
      .replaceAll('_', ' ')
      .split(' ')
      .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _label,
        style: TextStyle(
          color: _color,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}