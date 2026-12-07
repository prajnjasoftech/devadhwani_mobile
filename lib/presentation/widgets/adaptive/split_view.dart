import 'package:flutter/material.dart';
import '../../../core/responsive/responsive.dart';
import '../../../config/theme/app_theme.dart';

/// A widget that displays master-detail layout on larger screens
/// and navigates between views on smaller screens
class SplitView extends StatelessWidget {
  /// The list/master view
  final Widget master;

  /// The detail view
  final Widget? detail;

  /// Placeholder shown when no detail is selected
  final Widget? placeholder;

  /// Whether the detail view is currently shown (for phones)
  final bool showDetail;

  /// Callback when back is pressed in detail view on phone
  final VoidCallback? onDetailClose;

  /// Flex ratio for master pane (default 2)
  final int masterFlex;

  /// Flex ratio for detail pane (default 3)
  final int detailFlex;

  const SplitView({
    super.key,
    required this.master,
    this.detail,
    this.placeholder,
    this.showDetail = false,
    this.onDetailClose,
    this.masterFlex = 2,
    this.detailFlex = 3,
  });

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      compact: (context) => _buildCompactLayout(context),
      expanded: (context) => _buildExpandedLayout(context),
    );
  }

  /// On phones: show either master or detail
  Widget _buildCompactLayout(BuildContext context) {
    if (showDetail && detail != null) {
      return WillPopScope(
        onWillPop: () async {
          onDetailClose?.call();
          return false;
        },
        child: detail!,
      );
    }
    return master;
  }

  /// On tablets: show side-by-side
  Widget _buildExpandedLayout(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: masterFlex,
          child: master,
        ),
        const VerticalDivider(thickness: 1, width: 1),
        Expanded(
          flex: detailFlex,
          child: detail ?? placeholder ?? _buildDefaultPlaceholder(context),
        ),
      ],
    );
  }

  Widget _buildDefaultPlaceholder(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.touch_app_outlined,
              size: 64,
              color: AppColors.textHint,
            ),
            SizedBox(height: 16),
            Text(
              'Select an item to view details',
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A list tile designed for split view master lists
class SplitViewListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? trailing;
  final Widget? leading;
  final bool isSelected;
  final VoidCallback? onTap;

  const SplitViewListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leading,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primary.withOpacity(0.08) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: isSelected ? AppColors.primary : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Text(
                  trailing!,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
