import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Helpers for a fluid layout: content grows with the window up to a
/// readable width, then stays centred.
class Fluid {
  Fluid._();

  /// Widest the main content area gets on large screens.
  static const double pageMaxWidth = 1200;

  /// Widest a form (create/edit screens, profile) gets.
  static const double formMaxWidth = 760;

  /// Padding that keeps a full-screen child (such as the login form)
  /// at most [maxWidth] wide and centred, without extra wrapper widgets.
  static EdgeInsets centeredPadding(
    BuildContext context, {
    required double maxWidth,
    double horizontal = 16,
    double vertical = 16,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final side = math.max(horizontal, (width - maxWidth) / 2);
    return EdgeInsets.symmetric(horizontal: side, vertical: vertical);
  }
}

/// Keeps [child] at most [maxWidth] wide, centred at the top of the
/// available space. Below [maxWidth] it simply fills the width.
class FluidWidth extends StatelessWidget {
  final double maxWidth;
  final Widget child;

  const FluidWidth({
    super.key,
    this.maxWidth = Fluid.pageMaxWidth,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
