import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import '../../core/constants/app_colors.dart';
import '../../core/enums/user_role.dart';
import '../../features/auth/providers/auth_provider.dart';

class MainScaffold extends ConsumerWidget {
  final Widget child;

  const MainScaffold({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user     = ref.watch(currentUserProvider);
    final location = GoRouterState.of(context).matchedLocation;

    final navItems = _navItemsForRole(user?.role ?? UserRole.member);
    final currentIndex = _indexForLocation(location, navItems);

    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: navItems.asMap().entries.map((entry) {
                final index   = entry.key;
                final item    = entry.value;
                final isSelected = index == currentIndex;

                return GestureDetector(
                  onTap: () => context.go(item.path),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary.withOpacity(0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isSelected ? item.activeIcon : item.icon,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textTertiary,
                          size: 22,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  List<_NavItem> _navItemsForRole(UserRole role) {
    if (role.isAdmin) {
      return [
        _NavItem('Dashboard', '/dashboard', Iconsax.home,      Iconsax.home_15),
        _NavItem('Groups',    '/groups',    Iconsax.people,    Iconsax.people5),
        _NavItem('Loans',     '/loans',     Iconsax.money,     Iconsax.money5),
        _NavItem('Notifs',    '/notifications', Iconsax.notification, Iconsax.notification5),
        _NavItem('Profile',   '/profile',   Iconsax.user,      Iconsax.user5),
      ];
    }

    if (role.isLoanOfficer) {
      return [
        _NavItem('Dashboard', '/dashboard', Iconsax.home,      Iconsax.home_15),
        _NavItem('Groups',    '/groups',    Iconsax.people,    Iconsax.people5),
        _NavItem('Meetings',  '/meetings',  Iconsax.calendar,  Iconsax.calendar_15),
        _NavItem('Notifs',    '/notifications', Iconsax.notification, Iconsax.notification5),
        _NavItem('Profile',   '/profile',   Iconsax.user,      Iconsax.user5),
      ];
    }

    // Leaders + Members
    return [
      _NavItem('Home',     '/dashboard',     Iconsax.home,    Iconsax.home_15),
      _NavItem('Loans',    '/loans',         Iconsax.money,   Iconsax.money5),
      _NavItem('Meetings', '/meetings',      Iconsax.calendar,Iconsax.calendar_15),
      _NavItem('Notifs',   '/notifications', Iconsax.notification, Iconsax.notification5),
      _NavItem('Profile',  '/profile',       Iconsax.user,    Iconsax.user5),
    ];
  }

  int _indexForLocation(String location, List<_NavItem> items) {
    for (int i = 0; i < items.length; i++) {
      if (location.startsWith(items[i].path)) return i;
    }
    return 0;
  }
}

class _NavItem {
  final String label;
  final String path;
  final IconData icon;
  final IconData activeIcon;

  const _NavItem(this.label, this.path, this.icon, this.activeIcon);
}