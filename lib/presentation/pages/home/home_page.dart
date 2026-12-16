import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/dashboard/dashboard_bloc.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    context.read<DashboardBloc>().add(const LoadDashboard());
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user?.temple?.name ?? 'Devadhwani',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'Welcome, ${user?.name.split(' ').first ?? 'User'}',
              style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push('/profile'),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<DashboardBloc>().add(RefreshDashboard());
          await context.read<DashboardBloc>().stream.firstWhere(
                (state) => state is DashboardLoaded || state is DashboardError,
              );
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // This Month's Stats Card
              _MonthlyStatsCard(),
              const SizedBox(height: 24),

              // Menu Grid
              Text('Menu', style: AppTextStyles.headline3),
              const SizedBox(height: 12),
              _MenuGrid(),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthlyStatsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        if (state is DashboardLoaded) {
          final financial = state.stats.financial;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("This Month", style: AppTextStyles.subtitle1),
                      Text(
                        Formatters.monthYear(DateTime.now()),
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _QuickStatsLayout(
                    stats: [
                      _QuickStat(
                        label: 'Income',
                        value: Formatters.currencyCompact(financial?.totalIncome ?? 0),
                        color: AppColors.success,
                      ),
                      _QuickStat(
                        label: 'Expense',
                        value: Formatters.currencyCompact(financial?.totalExpense ?? 0),
                        color: AppColors.error,
                      ),
                      _QuickStat(
                        label: 'Net',
                        value: Formatters.currencyCompact(financial?.netBalance ?? 0),
                        color: AppColors.info,
                      ),
                      _QuickStat(
                        label: 'Pending',
                        value: Formatters.currencyCompact(financial?.pendingReceivables ?? 0),
                        color: AppColors.warning,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }

        // Loading state
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("This Month", style: AppTextStyles.subtitle1),
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const _QuickStatsLayout(
                  stats: [
                    _QuickStat(label: 'Income', value: '-', color: AppColors.success),
                    _QuickStat(label: 'Expense', value: '-', color: AppColors.error),
                    _QuickStat(label: 'Net', value: '-', color: AppColors.info),
                    _QuickStat(label: 'Pending', value: '-', color: AppColors.warning),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Lays out the four monthly figures: 2 x 2 on a phone, one row of
/// four when the card is wide enough.
class _QuickStatsLayout extends StatelessWidget {
  final List<Widget> stats;

  const _QuickStatsLayout({required this.stats});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 520) {
          return Row(
            children: [for (final s in stats) Expanded(child: s)],
          );
        }
        return Column(
          children: [
            for (var i = 0; i < stats.length; i += 2) ...[
              if (i > 0) const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: stats[i]),
                  if (i + 1 < stats.length) Expanded(child: stats[i + 1]),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _QuickStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _QuickStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: AppTextStyles.headline3.copyWith(color: color),
        ),
        const SizedBox(height: 4),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}

class _MenuGrid extends StatelessWidget {
  static final _menuItems = [
    _MenuItem(
      icon: Icons.book,
      label: 'Bookings',
      color: Colors.blue,
      route: '/bookings',
    ),
    _MenuItem(
      icon: Icons.temple_hindu,
      label: "Today's Pooja",
      color: Colors.orange,
      route: '/daily-poojas',
    ),
    _MenuItem(
      icon: Icons.swap_horiz,
      label: 'Transactions',
      color: Colors.indigo,
      route: '/transactions',
    ),
    _MenuItem(
      icon: Icons.account_balance_wallet,
      label: 'Accounts',
      color: Colors.green,
      route: '/accounts',
    ),
    _MenuItem(
      icon: Icons.calendar_month,
      label: 'Calendar',
      color: Colors.purple,
      route: '/calendar',
    ),
    _MenuItem(
      icon: Icons.bar_chart,
      label: 'Reports',
      color: Colors.teal,
      route: '/reports',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 2 rows of 3 on phones and narrow tablets; all 6 tiles in one
        // row once each tile can be at least 120px wide. Either way the
        // rows are full, with no gaps at the end.
        final columns = constraints.maxWidth >= 720 ? 6 : 3;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1,
          ),
          itemCount: _menuItems.length,
          itemBuilder: (context, index) {
            final item = _menuItems[index];
            return _MenuItemCard(item: item);
          },
        );
      },
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final Color color;
  final String route;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.route,
  });
}

class _MenuItemCard extends StatelessWidget {
  final _MenuItem item;

  const _MenuItemCard({required this.item});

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
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: item.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: item.color, size: 28),
              ),
              const SizedBox(height: 8),
              Text(
                item.label,
                style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
