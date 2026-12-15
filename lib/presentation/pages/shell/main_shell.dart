import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';

class MainShell extends StatefulWidget {
  final Widget child;

  const MainShell({super.key, required this.child});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  static const _navItems = [
    _NavItem(icon: Icons.home_outlined, selectedIcon: Icons.home, label: 'Home', route: '/'),
    _NavItem(icon: Icons.swap_horiz_outlined, selectedIcon: Icons.swap_horiz, label: 'Transactions', route: '/transactions'),
    _NavItem(icon: Icons.account_balance_wallet_outlined, selectedIcon: Icons.account_balance_wallet, label: 'Accounts', route: '/accounts'),
    _NavItem(icon: Icons.bar_chart_outlined, selectedIcon: Icons.bar_chart, label: 'Reports', route: '/reports'),
    _NavItem(icon: Icons.settings_outlined, selectedIcon: Icons.settings, label: 'Settings', route: '/settings'),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateIndexFromRoute();
  }

  void _updateIndexFromRoute() {
    final location = GoRouterState.of(context).matchedLocation;

    int index = 0;
    for (int i = 0; i < _navItems.length; i++) {
      final route = _navItems[i].route;
      if (location == route || (route != '/' && location.startsWith(route))) {
        index = i;
        break;
      }
    }

    if (index != _currentIndex) {
      setState(() => _currentIndex = index);
    }
  }

  void _onNavTap(int index) {
    if (index != _currentIndex) {
      setState(() => _currentIndex = index);
      context.go(_navItems[index].route);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The bookings screens have their own "New Booking" button, so the
    // shell's "+" would only duplicate it there.
    final onBookings =
        GoRouterState.of(context).matchedLocation.startsWith('/bookings');

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onNavTap,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 65,
        destinations: _navItems.map((item) {
          return NavigationDestination(
            icon: Icon(item.icon),
            selectedIcon: Icon(item.selectedIcon, color: AppColors.primary),
            label: item.label,
          );
        }).toList(),
      ),
      floatingActionButton: onBookings
          ? null
          : FloatingActionButton(
              onPressed: () => context.push('/bookings/create'),
              tooltip: 'New Booking',
              child: const Icon(Icons.add),
            ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String route;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.route,
  });
}
