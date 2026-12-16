import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/responsive/responsive.dart';

/// App frame with fluid navigation:
/// - phones (< 600 wide): bottom navigation bar and a "+" button
/// - tablets (600 - 840): navigation rail on the left
/// - desktop / wide windows (>= 840): sidebar with logo and labels
///
/// On wide windows the page itself is kept to a readable width and
/// centred; forms are kept narrower than lists.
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
    _NavItem(
      icon: Icons.swap_horiz_outlined,
      selectedIcon: Icons.swap_horiz,
      label: 'Transactions',
      route: '/transactions',
      // The four screens listed on the Transactions page.
      sections: ['/bookings', '/donations', '/purchases', '/expenses'],
    ),
    _NavItem(icon: Icons.account_balance_wallet_outlined, selectedIcon: Icons.account_balance_wallet, label: 'Accounts', route: '/accounts'),
    _NavItem(icon: Icons.bar_chart_outlined, selectedIcon: Icons.bar_chart, label: 'Reports', route: '/reports'),
    _NavItem(icon: Icons.settings_outlined, selectedIcon: Icons.settings, label: 'Settings', route: '/settings'),
  ];

  /// Widths of the rail and the sidebar (NavigationRail defaults we use).
  static const double _railWidth = 80;
  static const double _sidebarWidth = 240;

  /// Routes that show a form; these get the narrower form width.
  static final _formRoute = RegExp(
    r'(/create|/edit|/add-payment|/new|^/profile|/printer)(/|$)',
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateIndexFromRoute();
  }

  void _updateIndexFromRoute() {
    final location = GoRouterState.of(context).matchedLocation;

    int index = 0;
    for (int i = 0; i < _navItems.length; i++) {
      if (_navItems[i].matches(location)) {
        index = i;
        break;
      }
    }

    if (index != _currentIndex) {
      setState(() => _currentIndex = index);
    }
  }

  void _onNavTap(int index) {
    final route = _navItems[index].route;
    // Also go when the tab is already highlighted but we're on one of its
    // inner screens (e.g. Bookings under Transactions).
    if (index != _currentIndex ||
        GoRouterState.of(context).matchedLocation != route) {
      setState(() => _currentIndex = index);
      context.go(route);
    }
  }

  void _newBooking() => context.push('/bookings/create');

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    // The bookings screens have their own "New Booking" button, so the
    // shell's "+" would only duplicate it there.
    final showNewBooking = !location.startsWith('/bookings');
    final maxWidth =
        _formRoute.hasMatch(location) ? Fluid.formMaxWidth : Fluid.pageMaxWidth;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        if (width < Breakpoints.compact) {
          return _buildPhone(showNewBooking);
        }

        final extended = width >= Breakpoints.sideDrawerMin;
        final navWidth = (extended ? _sidebarWidth : _railWidth) + 1;
        return Scaffold(
          backgroundColor: AppColors.background,
          body: Row(
            children: [
              _SideNav(
                items: _navItems,
                selectedIndex: _currentIndex,
                onSelected: _onNavTap,
                extended: extended,
                onNewBooking: showNewBooking ? _newBooking : null,
              ),
              const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
              Expanded(
                child: FluidWidth(
                  maxWidth: maxWidth,
                  child: _PagePanel(
                    framed: width - navWidth > maxWidth,
                    child: widget.child,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPhone(bool showNewBooking) {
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
      floatingActionButton: showNewBooking
          ? FloatingActionButton(
              onPressed: _newBooking,
              tooltip: 'New Booking',
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

/// Holds the current page. When there is room on both sides it gets
/// side borders, so the centred page reads as one panel.
class _PagePanel extends StatelessWidget {
  final bool framed;
  final Widget child;

  const _PagePanel({required this.framed, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!framed) return child;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: const BoxDecoration(
        border: Border.symmetric(
          vertical: BorderSide(color: AppColors.border),
        ),
      ),
      child: child,
    );
  }
}

/// Navigation rail (tablets) that becomes a labelled sidebar on wide screens.
class _SideNav extends StatelessWidget {
  final List<_NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool extended;
  final VoidCallback? onNewBooking;

  const _SideNav({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.extended,
    required this.onNewBooking,
  });

  @override
  Widget build(BuildContext context) {
    final Widget leading;
    if (extended) {
      leading = SizedBox(
        width: 208,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    height: 36,
                    semanticLabel: 'Devadhwani logo',
                  ),
                  const SizedBox(width: 10),
                  const Flexible(
                    child: Text(
                      'Devadhwani',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (onNewBooking != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ElevatedButton.icon(
                  onPressed: onNewBooking,
                  icon: const Icon(Icons.add),
                  label: const Text('New Booking'),
                ),
              ),
          ],
        ),
      );
    } else {
      leading = Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: Image.asset(
              'assets/images/logo.png',
              height: 32,
              semanticLabel: 'Devadhwani logo',
            ),
          ),
          if (onNewBooking != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FloatingActionButton(
                heroTag: null,
                elevation: 0,
                onPressed: onNewBooking,
                tooltip: 'New Booking',
                child: const Icon(Icons.add),
              ),
            ),
        ],
      );
    }

    return NavigationRail(
      extended: extended,
      minWidth: _MainShellState._railWidth,
      minExtendedWidth: _MainShellState._sidebarWidth,
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primary.withValues(alpha: 0.12),
      selectedIndex: selectedIndex,
      onDestinationSelected: onSelected,
      labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
      selectedLabelTextStyle: const TextStyle(
        color: AppColors.primary,
        fontWeight: FontWeight.w600,
      ),
      leading: leading,
      destinations: [
        for (final item in items)
          NavigationRailDestination(
            icon: Icon(item.icon),
            selectedIcon: Icon(item.selectedIcon, color: AppColors.primary),
            label: Text(item.label),
          ),
      ],
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String route;

  /// Other top-level screens that belong under this tab.
  final List<String> sections;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.route,
    this.sections = const [],
  });

  bool matches(String location) {
    bool under(String prefix) =>
        location == prefix || location.startsWith('$prefix/');
    if (route == '/') return location == '/';
    return under(route) || sections.any(under);
  }
}
