import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/dashboard_stats_model.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/dashboard/dashboard_bloc.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_shimmer.dart';
import 'widgets/dashboard_charts.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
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
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo.png',
              height: 34,
              semanticLabel: 'Devadhwani logo',
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, ${user?.name.split(' ').first ?? 'User'}',
                    style: const TextStyle(fontSize: 18),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (user?.temple != null)
                    Text(
                      user!.temple!.name,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<DashboardBloc>().add(RefreshDashboard());
            },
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
        child: BlocBuilder<DashboardBloc, DashboardState>(
          builder: (context, state) {
            if (state is DashboardLoading && state.previousStats == null) {
              return const _DashboardShimmer();
            }

            if (state is DashboardError) {
              return ErrorState(
                message: state.message,
                onRetry: () {
                  context.read<DashboardBloc>().add(const LoadDashboard());
                },
              );
            }

            DashboardStatsModel? stats;
            DateFilter currentFilter = DateFilter.thisMonth;
            bool isRefreshing = false;

            if (state is DashboardLoaded) {
              stats = state.stats;
              currentFilter = state.filter;
            } else if (state is DashboardLoading) {
              stats = state.previousStats;
              currentFilter = state.filter;
              isRefreshing = true;
            }

            if (stats == null) {
              return const Center(child: CircularProgressIndicator());
            }

            return _DashboardContent(
              stats: stats,
              currentFilter: currentFilter,
              isRefreshing: isRefreshing,
            );
          },
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  final DashboardStatsModel stats;
  final DateFilter currentFilter;
  final bool isRefreshing;

  const _DashboardContent({
    required this.stats,
    required this.currentFilter,
    this.isRefreshing = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Date Filter
        _DateFilterSelector(
          currentFilter: currentFilter,
          isRefreshing: isRefreshing,
        ),
        const SizedBox(height: 16),

        // Financial Summary (if available)
        if (stats.financial != null) ...[
          _SectionHeader(title: 'Financial Summary', subtitle: currentFilter.label),
          const SizedBox(height: 12),
          _FinancialSummaryCards(financial: stats.financial!),
          const SizedBox(height: 24),
        ],

        // Charts (same data as the web dashboard)
        if (stats.charts != null || stats.financial != null) ...[
          _SectionHeader(title: 'Trends', subtitle: currentFilter.label),
          const SizedBox(height: 12),
          if (stats.charts != null) ...[
            ChartCard(
              title: 'Income & Expense Trend',
              subtitle: 'Daily totals',
              child: IncomeExpenseTrendChart(charts: stats.charts!.upToToday),
            ),
            const SizedBox(height: 12),
          ],
          if (stats.financial != null) ...[
            ChartCard(
              title: 'Income Sources',
              child: SourceDonutChart(
                emptyMessage: 'No income for this period',
                slices: [
                  DonutSlice(
                    'Bookings',
                    stats.financial!.incomeBySource['booking'] ?? 0,
                    const Color(0xFF6366F1),
                  ),
                  DonutSlice(
                    'Donations',
                    stats.financial!.incomeBySource['donation'] ?? 0,
                    const Color(0xFF8B5CF6),
                  ),
                  DonutSlice(
                    'Other',
                    stats.financial!.incomeBySource['other'] ?? 0,
                    const Color(0xFFA78BFA),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ChartCard(
              title: 'Expense Sources',
              child: SourceDonutChart(
                emptyMessage: 'No expenses for this period',
                slices: [
                  DonutSlice(
                    'Purchases',
                    stats.financial!.expenseBySource['purchase'] ?? 0,
                    const Color(0xFFF59E0B),
                  ),
                  DonutSlice(
                    'Expenses',
                    stats.financial!.expenseBySource['expense'] ?? 0,
                    const Color(0xFFEF4444),
                  ),
                  DonutSlice(
                    'Salaries',
                    stats.financial!.expenseBySource['salary'] ?? 0,
                    const Color(0xFFEC4899),
                  ),
                  DonutSlice(
                    'Other Payments',
                    stats.financial!.expenseBySource['employee_payment'] ?? 0,
                    const Color(0xFFF97316),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (stats.charts != null) ...[
            ChartCard(
              title: 'Income by Account',
              child: IncomeByAccountBars(
                accounts: stats.charts!.incomeByAccount,
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
        ],

        // Today's Overview
        _SectionHeader(
          title: "Today's Overview",
          subtitle: Formatters.date(DateTime.now()),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.book,
                iconColor: AppColors.info,
                title: 'Bookings',
                value: stats.today.bookingsCount.toString(),
                subtitle: Formatters.currency(stats.today.bookingsAmount),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.payments,
                iconColor: AppColors.success,
                title: 'Collections',
                value: Formatters.currencyCompact(stats.today.collectionsAmount),
                subtitle: 'Received today',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _PoojaProgressCard(
          scheduled: stats.today.poojasScheduled,
          completed: stats.today.poojasCompleted,
        ),
        const SizedBox(height: 24),

        // Today's Schedule
        if (stats.todaySchedule.isNotEmpty) ...[
          _SectionHeader(
            title: "Today's Schedule",
            action: TextButton(
              onPressed: () => context.go('/daily-poojas'),
              child: const Text('View All'),
            ),
          ),
          const SizedBox(height: 12),
          _TodayScheduleCard(schedule: stats.todaySchedule),
          const SizedBox(height: 24),
        ],

        // Recent Bookings
        if (stats.recentBookings.isNotEmpty) ...[
          _SectionHeader(
            title: 'Recent Bookings',
            action: TextButton(
              onPressed: () => context.go('/bookings'),
              child: const Text('View All'),
            ),
          ),
          const SizedBox(height: 12),
          _RecentBookingsCard(bookings: stats.recentBookings),
          const SizedBox(height: 24),
        ],

        // Outstanding payments
        if (stats.outstanding.bookingsCount > 0) ...[
          _SectionHeader(
            title: 'Outstanding Payments',
            action: TextButton(
              onPressed: () => context.push('/bookings?payment_status=unpaid'),
              child: const Text('View All'),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.warning.withOpacity(0.05),
            child: ListTile(
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.warning_amber, color: AppColors.warning),
              ),
              title: Text(
                '${stats.outstanding.bookingsCount} bookings pending',
                style: AppTextStyles.subtitle1,
              ),
              subtitle: Text(
                'Total: ${Formatters.currency(stats.outstanding.totalAmount)}',
                style: AppTextStyles.body2,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/bookings?payment_status=unpaid'),
            ),
          ),
          const SizedBox(height: 24),
        ],

        // Quick Actions
        const _SectionHeader(title: 'Quick Actions'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickAction(
                icon: Icons.add_circle_outline,
                label: 'New Booking',
                onTap: () => context.push('/bookings/create'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickAction(
                icon: Icons.temple_hindu,
                label: 'Daily Poojas',
                onTap: () => context.go('/daily-poojas'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickAction(
                icon: Icons.volunteer_activism,
                label: 'Donations',
                onTap: () => context.go('/donations'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickAction(
                icon: Icons.assessment,
                label: 'Reports',
                onTap: () => context.go('/reports'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _DateFilterSelector extends StatelessWidget {
  final DateFilter currentFilter;
  final bool isRefreshing;

  const _DateFilterSelector({
    required this.currentFilter,
    this.isRefreshing = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.calendar_today, size: 20, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<DateFilter>(
                  value: currentFilter,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down),
                  items: DateFilter.values.map((filter) {
                    return DropdownMenuItem(
                      value: filter,
                      child: Text(filter.label),
                    );
                  }).toList(),
                  onChanged: (filter) {
                    if (filter != null) {
                      context.read<DashboardBloc>().add(ChangeDateFilter(filter));
                    }
                  },
                ),
              ),
            ),
            if (isRefreshing)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
      ),
    );
  }
}

class _FinancialSummaryCards extends StatelessWidget {
  final FinancialSummary financial;

  const _FinancialSummaryCards({required this.financial});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _FinancialCard(
                title: 'Total Income',
                amount: financial.totalIncome,
                color: AppColors.success,
                icon: Icons.arrow_upward,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _FinancialCard(
                title: 'Total Expense',
                amount: financial.totalExpense,
                color: AppColors.error,
                icon: Icons.arrow_downward,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _FinancialCard(
                title: 'Net Balance',
                amount: financial.netBalance,
                color: financial.netBalance >= 0 ? AppColors.success : AppColors.error,
                icon: Icons.account_balance_wallet,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _FinancialCard(
                title: 'Pending',
                amount: financial.pendingReceivables,
                color: AppColors.warning,
                icon: Icons.pending_actions,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FinancialCard extends StatelessWidget {
  final String title;
  final double amount;
  final Color color;
  final IconData icon;

  const _FinancialCard({
    required this.title,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      Formatters.currencyCompact(amount),
                      style: AppTextStyles.headline3.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayScheduleCard extends StatelessWidget {
  final List<TodayScheduleItem> schedule;

  const _TodayScheduleCard({required this.schedule});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: schedule.take(5).map((item) {
          return ListTile(
            dense: true,
            title: Text(item.poojaName, style: AppTextStyles.subtitle2),
            subtitle: Text(item.deityName, style: AppTextStyles.caption),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${item.completedCount}',
                  style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold),
                ),
                Text(' / ${item.totalCount}', style: AppTextStyles.body2),
                if (item.pendingCount > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${item.pendingCount} pending',
                      style: TextStyle(fontSize: 10, color: AppColors.warning),
                    ),
                  ),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _RecentBookingsCard extends StatelessWidget {
  final List<RecentBooking> bookings;

  const _RecentBookingsCard({required this.bookings});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: bookings.take(5).map((booking) {
          return ListTile(
            dense: true,
            onTap: () => context.push('/bookings/${booking.id}'),
            title: Text(booking.bookingNumber, style: AppTextStyles.subtitle2),
            subtitle: Text(
              '${booking.contactName ?? 'No contact'} • ${booking.bookingDate}',
              style: AppTextStyles.caption,
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(Formatters.currency(booking.totalAmount), style: AppTextStyles.subtitle2),
                _PaymentStatusBadge(status: booking.paymentStatus),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PaymentStatusBadge extends StatelessWidget {
  final String status;

  const _PaymentStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;

    switch (status) {
      case 'paid':
        color = AppColors.success;
        label = 'Paid';
        break;
      case 'partial':
      case 'partially_paid':
        color = AppColors.warning;
        label = 'Partial';
        break;
      default:
        color = AppColors.error;
        label = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;

  const _SectionHeader({required this.title, this.subtitle, this.action});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.headline3),
              if (subtitle != null) Text(subtitle!, style: AppTextStyles.caption),
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final String subtitle;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 8),
                Text(title, style: AppTextStyles.subtitle2),
              ],
            ),
            const SizedBox(height: 12),
            Text(value, style: AppTextStyles.headline2),
            const SizedBox(height: 4),
            Text(subtitle, style: AppTextStyles.caption, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _PoojaProgressCard extends StatelessWidget {
  final int scheduled;
  final int completed;

  const _PoojaProgressCard({required this.scheduled, required this.completed});

  @override
  Widget build(BuildContext context) {
    final pending = scheduled - completed;
    final progress = scheduled > 0 ? completed / scheduled : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.temple_hindu, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 8),
                const Text("Today's Poojas", style: AppTextStyles.subtitle2),
                const Spacer(),
                Text(
                  '$completed / $scheduled',
                  style: AppTextStyles.subtitle1.copyWith(color: AppColors.primary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: AppColors.divider,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$completed completed', style: AppTextStyles.caption.copyWith(color: AppColors.success)),
                if (pending > 0)
                  Text('$pending pending', style: AppTextStyles.caption.copyWith(color: AppColors.warning)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: AppTextStyles.subtitle2)),
              const Icon(Icons.chevron_right, color: AppColors.textHint, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardShimmer extends StatelessWidget {
  const _DashboardShimmer();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      children: const [
        CardShimmer(height: 50),
        SizedBox(height: 16),
        LoadingShimmer(width: 150, height: 24),
        SizedBox(height: 12),
        Row(children: [
          Expanded(child: CardShimmer(height: 80)),
          SizedBox(width: 12),
          Expanded(child: CardShimmer(height: 80)),
        ]),
        SizedBox(height: 12),
        Row(children: [
          Expanded(child: CardShimmer(height: 80)),
          SizedBox(width: 12),
          Expanded(child: CardShimmer(height: 80)),
        ]),
        SizedBox(height: 24),
        LoadingShimmer(width: 120, height: 24),
        SizedBox(height: 12),
        Row(children: [
          Expanded(child: CardShimmer(height: 120)),
          SizedBox(width: 12),
          Expanded(child: CardShimmer(height: 120)),
        ]),
        SizedBox(height: 12),
        CardShimmer(height: 100),
        SizedBox(height: 24),
        CardShimmer(height: 200),
      ],
    );
  }
}
