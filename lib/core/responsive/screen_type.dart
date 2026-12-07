import 'package:flutter/material.dart';
import 'breakpoints.dart';

/// Represents the current screen size category
enum ScreenType {
  /// Phone in portrait mode (< 600dp)
  compact,

  /// Tablet in portrait or large phone in landscape (600-840dp)
  medium,

  /// Tablet in landscape or small desktop (> 840dp)
  expanded;

  /// Create ScreenType from width
  static ScreenType fromWidth(double width) {
    if (width < Breakpoints.compact) {
      return ScreenType.compact;
    } else if (width < Breakpoints.medium) {
      return ScreenType.medium;
    } else {
      return ScreenType.expanded;
    }
  }
}

/// Extension to get screen type from BuildContext
extension ScreenTypeExtension on BuildContext {
  /// Get the current screen type based on width
  ScreenType get screenType {
    final width = MediaQuery.of(this).size.width;
    return ScreenType.fromWidth(width);
  }

  /// Check if current screen is compact (phone)
  bool get isCompact => screenType == ScreenType.compact;

  /// Check if current screen is medium (tablet portrait)
  bool get isMedium => screenType == ScreenType.medium;

  /// Check if current screen is expanded (tablet landscape)
  bool get isExpanded => screenType == ScreenType.expanded;

  /// Check if should show bottom navigation
  bool get showBottomNav => MediaQuery.of(this).size.width < Breakpoints.bottomNavMax;

  /// Check if should show navigation rail
  bool get showNavRail {
    final width = MediaQuery.of(this).size.width;
    return width >= Breakpoints.navRailMin && width < Breakpoints.navRailMax;
  }

  /// Check if should show side drawer
  bool get showSideDrawer => MediaQuery.of(this).size.width >= Breakpoints.sideDrawerMin;

  /// Check if should use split view (master-detail)
  bool get useSplitView => MediaQuery.of(this).size.width >= Breakpoints.splitViewMin;

  /// Check if should use two-column form layout
  bool get useTwoColumnForm => MediaQuery.of(this).size.width >= Breakpoints.twoColumnFormMin;

  /// Get number of grid columns for current width
  int get gridColumns => Breakpoints.gridColumns(MediaQuery.of(this).size.width);
}

