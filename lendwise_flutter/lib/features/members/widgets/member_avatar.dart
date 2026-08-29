import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class MemberAvatar extends StatelessWidget {
  final String name;
  final String role;
  final double radius;
  final bool showBadge;

  const MemberAvatar({
    super.key,
    required this.name,
    required this.role,
    this.radius = 24,
    this.showBadge = true,
  });

  Color get _roleColor => switch (role) {
    'chairperson' => AppColors.chairColor,
    'treasurer'   => AppColors.treasurerColor,
    'secretary'   => AppColors.secretaryColor,
    _             => AppColors.memberColor,
  };

  String get _initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, min(2, name.length)).toUpperCase();
  }

  int min(int a, int b) => a < b ? a : b;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: _roleColor.withOpacity(0.15),
          child: Text(
            _initials,
            style: TextStyle(
              color: _roleColor,
              fontWeight: FontWeight.w700,
              fontSize: radius * 0.6,
            ),
          ),
        ),
        if (showBadge && role != 'member')
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: radius * 0.65,
              height: radius * 0.65,
              decoration: BoxDecoration(
                color: _roleColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 1.5,
                ),
              ),
              child: Icon(
                _roleIcon,
                size: radius * 0.35,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }

  IconData get _roleIcon => switch (role) {
    'chairperson' => Icons.star_rounded,
    'treasurer'   => Icons.account_balance_wallet_rounded,
    'secretary'   => Icons.edit_rounded,
    _             => Icons.person_rounded,
  };
}