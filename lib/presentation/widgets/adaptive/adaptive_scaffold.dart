import 'package:flutter/material.dart';
import '../../../core/responsive/responsive.dart';
import '../../../config/theme/app_theme.dart';

/// Navigation destination item
class AdaptiveDestination {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;

  const AdaptiveDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.route,
  });
}

/// Adaptive scaffold that switches between bottom nav, rail, and drawer
/// based on screen size
class AdaptiveScaffold extends StatelessWidget {
  /// The main content to display
  final Widget child;

  /// List of navigation destinations
  final List<AdaptiveDestination> destinations;

  /// Currently selected index
  final int selectedIndex;

  /// Callback when destination is selected
  final ValueChanged<int> onDestinationSelected;

  /// Optional FAB
  final FloatingActionButton? floatingActionButton;

  /// Optional app bar for compact mode
  final PreferredSizeWidget? appBar;

  /// Secondary content for split view (detail pane)
  final Widget? secondaryContent;

  /// Whether to show the secondary content
  final bool showSecondaryContent;

  const AdaptiveScaffold({
    super.key,
    required this.child,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.floatingActionButton,
    this.appBar,
    this.secondaryContent,
    this.showSecondaryContent = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final screenType = ScreenType.fromWidth(width);

        switch (screenType) {
          case ScreenType.compact:
            return _buildCompactLayout(context);
          case ScreenType.medium:
            return _buildMediumLayout(context);
          case ScreenType.expanded:
            return _buildExpandedLayout(context);
        }
      },
    );
  }

  /// Compact: Bottom navigation bar (phones)
  Widget _buildCompactLayout(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onDestinationSelected,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primary.withOpacity(0.1),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: destinations
            .map((d) => NavigationDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon, color: AppColors.primary),
                  label: d.label,
                ))
            .toList(),
      ),
      floatingActionButton: floatingActionButton,
    );
  }

  /// Medium: Navigation rail (tablet portrait)
  Widget _buildMediumLayout(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: selectedIndex,
            onDestinationSelected: onDestinationSelected,
            backgroundColor: AppColors.surface,
            indicatorColor: AppColors.primary.withOpacity(0.1),
            labelType: NavigationRailLabelType.all,
            leading: floatingActionButton != null
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: FloatingActionButton(
                      onPressed: () {
                        // Trigger FAB action
                        (floatingActionButton as FloatingActionButton).onPressed?.call();
                      },
                      child: floatingActionButton!.child,
                    ),
                  )
                : null,
            destinations: destinations
                .map((d) => NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon, color: AppColors.primary),
                      label: Text(d.label),
                    ))
                .toList(),
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: child),
        ],
      ),
    );
  }

  /// Expanded: Side drawer with optional split view (tablet landscape)
  Widget _buildExpandedLayout(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Navigation drawer
          SizedBox(
            width: 256,
            child: _NavigationDrawer(
              destinations: destinations,
              selectedIndex: selectedIndex,
              onDestinationSelected: onDestinationSelected,
              floatingActionButton: floatingActionButton,
            ),
          ),
          const VerticalDivider(thickness: 1, width: 1),
          // Main content
          Expanded(
            flex: showSecondaryContent && secondaryContent != null ? 2 : 1,
            child: child,
          ),
          // Detail pane (split view)
          if (showSecondaryContent && secondaryContent != null) ...[
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(
              flex: 3,
              child: secondaryContent!,
            ),
          ],
        ],
      ),
    );
  }
}

/// Custom navigation drawer for expanded layout
class _NavigationDrawer extends StatelessWidget {
  final List<AdaptiveDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final FloatingActionButton? floatingActionButton;

  const _NavigationDrawer({
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      child: SafeArea(
        child: Column(
          children: [
            // Header with logo/title
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.temple_hindu,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Devadhwani',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // FAB if provided
            if (floatingActionButton != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: floatingActionButton!.onPressed,
                    icon: floatingActionButton!.child ?? const Icon(Icons.add),
                    label: const Text('New Booking'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),
            // Navigation items
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: destinations.length,
                itemBuilder: (context, index) {
                  final destination = destinations[index];
                  final isSelected = index == selectedIndex;

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    child: Material(
                      color: isSelected
                          ? AppColors.primary.withOpacity(0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: () => onDestinationSelected(index),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected
                                    ? destination.selectedIcon
                                    : destination.icon,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                                size: 24,
                              ),
                              const SizedBox(width: 16),
                              Text(
                                destination.label,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
