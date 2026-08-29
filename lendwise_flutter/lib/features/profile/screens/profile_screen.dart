import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:toastification/toastification.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../features/auth/providers/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final authState = ref.watch(authProvider);

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── App Bar ─────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            backgroundColor: _roleColor(user.role.name),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _roleColor(user.role.name),
                      _roleColor(user.role.name).withOpacity(0.7),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 20),

                      // Avatar
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 3,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            _initials(user.name),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Name
                      Text(
                        user.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 4),

                      // Role badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          user.role.displayName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Page Content ─────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Account Information ───────────────────────
                  _SectionCard(
                    title: 'Account Information',
                    children: [
                      _InfoTile(
                        icon: Iconsax.sms,
                        label: 'Email',
                        value: user.email,
                      ),
                      _InfoTile(
                        icon: Iconsax.call,
                        label: 'Phone',
                        value: user.phone ?? '—',
                      ),
                      _InfoTile(
                        icon: Iconsax.mobile,
                        label: 'M-Pesa',
                        value: user.mpesaNumber ?? '—',
                      ),
                      _InfoTile(
                        icon: Iconsax.card,
                        label: 'ID / Passport',
                        value: user.idNumber ?? '—',
                      ),
                      _InfoTile(
                        icon: Iconsax.shield_tick,
                        label: 'Account Status',
                        value: user.isActive ? 'Active' : 'Inactive',
                        valueColor: user.isActive
                            ? AppColors.accentGreen
                            : AppColors.accentRed,
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── Settings ──────────────────────────────────
                  _SectionCard(
                    title: 'Settings',
                    children: [
                      _ActionTile(
                        icon: Iconsax.lock,
                        label: 'Change Password',
                        color: AppColors.primary,
                        onTap: () =>
                            context.push('/profile/change-password'),
                      ),
                      _ActionTile(
                        icon: Iconsax.notification,
                        label: 'Notifications',
                        color: AppColors.accent,
                        onTap: () => context.go('/notifications'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── About ─────────────────────────────────────
                  _SectionCard(
                    title: 'About',
                    children: [
                      _InfoTile(
                        icon: Iconsax.info_circle,
                        label: 'App Version',
                        value: 'LendWise v1.0.0',
                      ),
                      _InfoTile(
                        icon: Iconsax.building,
                        label: 'Company',
                        value: 'LendWise Microfinance',
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // ── Logout ────────────────────────────────────
                  AppButton(
                    label: 'Logout',
                    type: ButtonType.danger,
                    icon: Iconsax.logout,
                    isLoading: authState.isLoading,
                    onPressed: () => _showLogoutDialog(context, ref),
                  ),

                  const SizedBox(height: 12),

                  // ── Logout All Devices ────────────────────────
                  AppButton(
                    label: 'Logout All Devices',
                    type: ButtonType.ghost,
                    icon: Iconsax.devices,
                    isLoading: authState.isLoading,
                    onPressed: () =>
                        _showLogoutAllDialog(context, ref),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // LOGOUT DIALOG
  // ─────────────────────────────────────────────────────────────

  void _showLogoutDialog(
      BuildContext context,
      WidgetRef ref,
      ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Logout'),
          content: const Text(
            'Are you sure you want to logout from LendWise?',
          ),
          actions: [
            // Cancel
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Cancel'),
            ),

            // Logout
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentRed,
              ),
              onPressed: () async {
                // Close ONLY the dialog
                Navigator.of(dialogContext).pop();

                // Perform logout
                await ref
                    .read(authProvider.notifier)
                    .logout();
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────
  // LOGOUT ALL DEVICES DIALOG
  // ─────────────────────────────────────────────────────────────

  void _showLogoutAllDialog(
      BuildContext context,
      WidgetRef ref,
      ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Logout All Devices'),
          content: const Text(
            'This will log you out from all devices '
                'including this one. Continue?',
          ),
          actions: [
            // Cancel
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Cancel'),
            ),

            // Logout All
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentRed,
              ),
              onPressed: () async {
                // Close ONLY the dialog
                Navigator.of(dialogContext).pop();

                // Perform logout
                await ref
                    .read(authProvider.notifier)
                    .logout();
              },
              child: const Text('Logout All'),
            ),
          ],
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────
  // ROLE COLOR
  // ─────────────────────────────────────────────────────────────

  Color _roleColor(String role) {
    return switch (role) {
      'admin' => AppColors.adminColor,
      'loan_officer' => AppColors.officerColor,
      'chairperson' => AppColors.chairColor,
      'treasurer' => AppColors.treasurerColor,
      'secretary' => AppColors.secretaryColor,
      _ => AppColors.memberColor,
    };
  }

  // ─────────────────────────────────────────────────────────────
  // INITIALS
  // ─────────────────────────────────────────────────────────────

  String _initials(String name) {
    final parts = name.trim().split(' ');

    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }

    return name
        .substring(0, name.length.clamp(0, 2))
        .toUpperCase();
  }
}

// ────────────────────────────────────────────────────────────────
// SECTION CARD
// ────────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              16,
              12,
              16,
              8,
            ),
            child: Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium,
            ),
          ),

          const Divider(height: 1),

          ...children.asMap().entries.map(
                (entry) => Column(
              children: [
                entry.value,
                if (entry.key < children.length - 1)
                  const Divider(height: 1),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ────────────────────────────────────────────────────────────────
// INFO TILE
// ────────────────────────────────────────────────────────────────

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              icon,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(
                    color: AppColors.textTertiary,
                    fontSize: 11,
                  ),
                ),

                Text(
                  value,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(
                    color: valueColor ??
                        AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ────────────────────────────────────────────────────────────────
// ACTION TILE
// ────────────────────────────────────────────────────────────────

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final String? subtitle;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                icon,
                size: 16,
                color: color,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(
                      fontSize: 14,
                    ),
                  ),

                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall,
                    ),
                ],
              ),
            ),

            Icon(
              Iconsax.arrow_right_3,
              size: 14,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}