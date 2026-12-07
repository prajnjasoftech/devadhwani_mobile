import 'package:flutter/material.dart';
import 'screen_type.dart';
import 'breakpoints.dart';

/// A widget that builds different layouts based on screen size
class ResponsiveBuilder extends StatelessWidget {
  /// Builder for compact screens (phones)
  final Widget Function(BuildContext context) compact;

  /// Builder for medium screens (tablet portrait) - falls back to compact if null
  final Widget Function(BuildContext context)? medium;

  /// Builder for expanded screens (tablet landscape) - falls back to medium/compact if null
  final Widget Function(BuildContext context)? expanded;

  const ResponsiveBuilder({
    super.key,
    required this.compact,
    this.medium,
    this.expanded,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final screenType = ScreenType.fromWidth(width);

        switch (screenType) {
          case ScreenType.expanded:
            return expanded?.call(context) ??
                medium?.call(context) ??
                compact(context);
          case ScreenType.medium:
            return medium?.call(context) ?? compact(context);
          case ScreenType.compact:
            return compact(context);
        }
      },
    );
  }
}

/// A widget that shows/hides content based on screen size
class ResponsiveVisibility extends StatelessWidget {
  final Widget child;

  /// Show on compact screens (phones)
  final bool visibleOnCompact;

  /// Show on medium screens (tablet portrait)
  final bool visibleOnMedium;

  /// Show on expanded screens (tablet landscape)
  final bool visibleOnExpanded;

  /// Replacement widget when not visible
  final Widget? replacement;

  const ResponsiveVisibility({
    super.key,
    required this.child,
    this.visibleOnCompact = true,
    this.visibleOnMedium = true,
    this.visibleOnExpanded = true,
    this.replacement,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenType = ScreenType.fromWidth(constraints.maxWidth);

        bool isVisible;
        switch (screenType) {
          case ScreenType.compact:
            isVisible = visibleOnCompact;
            break;
          case ScreenType.medium:
            isVisible = visibleOnMedium;
            break;
          case ScreenType.expanded:
            isVisible = visibleOnExpanded;
            break;
        }

        if (isVisible) {
          return child;
        }

        return replacement ?? const SizedBox.shrink();
      },
    );
  }
}

/// A widget that constrains content width for better readability
class ResponsiveContentConstraint extends StatelessWidget {
  final Widget child;

  /// Maximum width for content
  final double maxWidth;

  /// Center the content horizontally
  final bool center;

  /// Padding around the content
  final EdgeInsets? padding;

  const ResponsiveContentConstraint({
    super.key,
    required this.child,
    this.maxWidth = Breakpoints.maxContentWidth,
    this.center = true,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    );

    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    if (center) {
      content = Center(child: content);
    }

    return content;
  }
}

/// A responsive grid that adjusts columns based on screen width
class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;

  /// Spacing between items
  final double spacing;

  /// Cross axis spacing
  final double? crossAxisSpacing;

  /// Fixed number of columns (overrides responsive behavior)
  final int? columns;

  /// Aspect ratio for grid items
  final double childAspectRatio;

  const ResponsiveGrid({
    super.key,
    required this.children,
    this.spacing = 16,
    this.crossAxisSpacing,
    this.columns,
    this.childAspectRatio = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columnCount = columns ?? Breakpoints.gridColumns(constraints.maxWidth);

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columnCount,
            mainAxisSpacing: spacing,
            crossAxisSpacing: crossAxisSpacing ?? spacing,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: children.length,
          itemBuilder: (context, index) => children[index],
        );
      },
    );
  }
}

/// A widget for responsive padding based on screen size
class ResponsivePadding extends StatelessWidget {
  final Widget child;

  /// Padding for compact screens
  final EdgeInsets compact;

  /// Padding for medium screens
  final EdgeInsets? medium;

  /// Padding for expanded screens
  final EdgeInsets? expanded;

  const ResponsivePadding({
    super.key,
    required this.child,
    this.compact = const EdgeInsets.all(16),
    this.medium,
    this.expanded,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenType = ScreenType.fromWidth(constraints.maxWidth);

        EdgeInsets padding;
        switch (screenType) {
          case ScreenType.expanded:
            padding = expanded ?? medium ?? compact;
            break;
          case ScreenType.medium:
            padding = medium ?? compact;
            break;
          case ScreenType.compact:
            padding = compact;
            break;
        }

        return Padding(padding: padding, child: child);
      },
    );
  }
}
