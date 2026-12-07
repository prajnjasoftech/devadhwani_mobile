/// Responsive breakpoints following Material Design 3 guidelines
/// https://m3.material.io/foundations/layout/applying-layout/window-size-classes
class Breakpoints {
  Breakpoints._();

  /// Compact: Phones in portrait (< 600dp)
  static const double compact = 600;

  /// Medium: Tablets in portrait, foldables (600-840dp)
  static const double medium = 840;

  /// Expanded: Tablets in landscape, desktops (> 840dp)
  static const double expanded = 1200;

  /// Large: Large tablets, desktops (> 1200dp)
  static const double large = 1600;

  // Navigation breakpoints
  /// Show bottom nav below this width
  static const double bottomNavMax = 600;

  /// Show navigation rail between these widths
  static const double navRailMin = 600;
  static const double navRailMax = 840;

  /// Show side drawer above this width
  static const double sideDrawerMin = 840;

  // Content breakpoints
  /// Max content width for readability
  static const double maxContentWidth = 1200;

  /// Use split view (master-detail) above this width
  static const double splitViewMin = 840;

  // Grid breakpoints
  /// Number of grid columns based on width
  static int gridColumns(double width) {
    if (width < compact) return 1;
    if (width < medium) return 2;
    if (width < expanded) return 3;
    return 4;
  }

  // Form layout
  /// Use two-column form above this width
  static const double twoColumnFormMin = 600;
}
