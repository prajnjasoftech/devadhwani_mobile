import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../bloc/auth/auth_bloc.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Master Data Section
          _SectionHeader(title: 'Master Data'),
          const SizedBox(height: 12),
          _SettingsGrid(
            items: [
              _SettingsItem(
                icon: Icons.auto_awesome,
                label: 'Deities',
                color: Colors.amber,
                route: '/settings/deities',
              ),
              _SettingsItem(
                icon: Icons.temple_hindu,
                label: 'Poojas',
                color: Colors.orange,
                route: '/settings/poojas',
              ),
              _SettingsItem(
                icon: Icons.badge,
                label: 'Employees',
                color: Colors.indigo,
                route: '/settings/employees',
              ),
            ],
          ),
          const SizedBox(height: 24),

          // User Management Section
          _SectionHeader(title: 'User Management'),
          const SizedBox(height: 12),
          _SettingsGrid(
            items: [
              _SettingsItem(
                icon: Icons.people,
                label: 'Users',
                color: Colors.blue,
                route: '/settings/users',
              ),
              _SettingsItem(
                icon: Icons.admin_panel_settings,
                label: 'Roles',
                color: Colors.purple,
                route: '/settings/roles',
              ),
            ],
          ),
          const SizedBox(height: 24),

          // App Settings Section
          _SectionHeader(title: 'App Settings'),
          const SizedBox(height: 12),
          _SettingsListTile(
            icon: Icons.business,
            label: 'Temple Settings',
            subtitle: 'Temple details and configuration',
            onTap: () => context.push('/settings/temple'),
          ),
          _SettingsListTile(
            icon: Icons.print,
            label: 'Printer Settings',
            subtitle: 'Configure thermal printer',
            onTap: () => context.push('/settings/printer'),
          ),
          _SettingsListTile(
            icon: Icons.people_outline,
            label: 'Devotees',
            subtitle: 'Manage devotee records',
            onTap: () => context.push('/devotees'),
          ),
          const SizedBox(height: 24),

          // Account Section
          _SectionHeader(title: 'Account'),
          const SizedBox(height: 12),
          _SettingsListTile(
            icon: Icons.person,
            label: 'Profile',
            subtitle: 'View and edit your profile',
            onTap: () => context.push('/profile'),
          ),
          _SettingsListTile(
            icon: Icons.logout,
            label: 'Logout',
            subtitle: 'Sign out from your account',
            color: AppColors.error,
            onTap: () => _showLogoutDialog(context),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<AuthBloc>().add(AuthLogoutRequested());
            },
            child: Text('Logout', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTextStyles.subtitle1.copyWith(color: AppColors.textSecondary),
    );
  }
}

class _SettingsGrid extends StatelessWidget {
  final List<_SettingsItem> items;

  const _SettingsGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      // Tiles keep roughly the same size; more columns appear as the
      // screen gets wider (3 on a phone).
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 160,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _SettingsItemCard(item: item);
      },
    );
  }
}

class _SettingsItem {
  final IconData icon;
  final String label;
  final Color color;
  final String route;

  const _SettingsItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.route,
  });
}

class _SettingsItemCard extends StatelessWidget {
  final _SettingsItem item;

  const _SettingsItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: () => context.push(item.route),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: item.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(item.icon, color: item.color, size: 24),
              ),
              const SizedBox(height: 8),
              Text(
                item.label,
                style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsListTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color? color;
  final VoidCallback onTap;

  const _SettingsListTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: (color ?? AppColors.primary).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color ?? AppColors.primary, size: 22),
        ),
        title: Text(label, style: TextStyle(color: color)),
        subtitle: Text(subtitle, style: AppTextStyles.caption),
        trailing: Icon(Icons.chevron_right, color: AppColors.textHint),
        onTap: onTap,
      ),
    );
  }
}
