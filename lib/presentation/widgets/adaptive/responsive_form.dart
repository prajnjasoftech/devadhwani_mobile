import 'package:flutter/material.dart';
import '../../../core/responsive/responsive.dart';

/// A form field row that adapts to screen size
/// Shows fields side by side on larger screens
class ResponsiveFormRow extends StatelessWidget {
  final List<Widget> children;

  /// Spacing between fields
  final double spacing;

  /// Whether to always stack vertically
  final bool forceVertical;

  const ResponsiveFormRow({
    super.key,
    required this.children,
    this.spacing = 16,
    this.forceVertical = false,
  });

  @override
  Widget build(BuildContext context) {
    if (forceVertical || children.length == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children
            .expand((child) => [child, SizedBox(height: spacing)])
            .toList()
          ..removeLast(),
      );
    }

    return ResponsiveBuilder(
      compact: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children
            .expand((child) => [child, SizedBox(height: spacing)])
            .toList()
          ..removeLast(),
      ),
      medium: (context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children
            .expand((child) => [
                  Expanded(child: child),
                  SizedBox(width: spacing),
                ])
            .toList()
          ..removeLast(),
      ),
    );
  }
}

/// A form section with title
class FormSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final EdgeInsets? padding;

  const FormSection({
    super.key,
    required this.title,
    required this.children,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

/// A dialog that shows as bottom sheet on phones and dialog on tablets
Future<T?> showAdaptiveDialog<T>({
  required BuildContext context,
  required Widget child,
  bool isDismissible = true,
  bool useRootNavigator = true,
  double? maxWidth,
}) {
  final width = MediaQuery.of(context).size.width;

  if (width < 600) {
    // Phone: show as bottom sheet
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      useRootNavigator: useRootNavigator,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: SafeArea(child: child),
        ),
      ),
    );
  } else {
    // Tablet: show as centered dialog
    return showDialog<T>(
      context: context,
      barrierDismissible: isDismissible,
      useRootNavigator: useRootNavigator,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth ?? 500,
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// A page that constrains its width on larger screens
class ResponsivePage extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsets padding;
  final bool addSafeArea;

  const ResponsivePage({
    super.key,
    required this.child,
    this.maxWidth = 800,
    this.padding = const EdgeInsets.all(16),
    this.addSafeArea = true,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );

    if (addSafeArea) {
      content = SafeArea(child: content);
    }

    return content;
  }
}
