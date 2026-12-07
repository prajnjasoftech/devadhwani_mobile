import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/printing/printing.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/daily_pooja_model.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/daily_pooja/daily_pooja_bloc.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_shimmer.dart';

class DailyPoojaPage extends StatefulWidget {
  const DailyPoojaPage({super.key});

  @override
  State<DailyPoojaPage> createState() => _DailyPoojaPageState();
}

class _DailyPoojaPageState extends State<DailyPoojaPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  CalendarFormat _calendarFormat = CalendarFormat.week;
  DailyPoojaScheduleModel? _selectedSchedule;

  @override
  void initState() {
    super.initState();
    context.read<DailyPoojaBloc>().add(LoadDailyPoojas());
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;
    final canComplete = user?.hasPermission('daily_poojas.update') ?? false;
    final isExpanded = context.isExpanded;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Poojas'),
        actions: [
          // Print button
          BlocBuilder<DailyPoojaBloc, DailyPoojaState>(
            builder: (context, state) {
              if (state is DailyPoojaLoaded && state.schedules.isNotEmpty) {
                return IconButton(
                  icon: const Icon(Icons.print),
                  tooltip: 'Print Daily List',
                  onPressed: () => _printDailyList(context, state),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<DailyPoojaBloc>().add(RefreshDailyPoojas());
            },
          ),
        ],
      ),
      body: ResponsiveBuilder(
        compact: (context) => _buildCompactLayout(canComplete),
        expanded: (context) => _buildExpandedLayout(canComplete),
      ),
      // Batch complete FAB
      floatingActionButton: BlocBuilder<DailyPoojaBloc, DailyPoojaState>(
        builder: (context, state) {
          if (state is DailyPoojaLoaded &&
              state.hasSelection &&
              canComplete) {
            return FloatingActionButton.extended(
              onPressed: () {
                _showBatchCompleteDialog(context, state.selectedIds.length);
              },
              icon: const Icon(Icons.check_circle),
              label: Text('Complete (${state.selectedIds.length})'),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildCompactLayout(bool canComplete) {
    return Column(
      children: [
        _buildCalendar(),
        const Divider(height: 1),
        _buildStatsBar(),
        Expanded(child: _buildScheduleList(canComplete)),
      ],
    );
  }

  Widget _buildExpandedLayout(bool canComplete) {
    return Row(
      children: [
        // Left side - Calendar and List
        Expanded(
          flex: 2,
          child: Column(
            children: [
              _buildCalendar(),
              const Divider(height: 1),
              _buildStatsBar(),
              Expanded(child: _buildScheduleList(canComplete)),
            ],
          ),
        ),
        const VerticalDivider(width: 1),
        // Right side - Detail panel
        Expanded(
          flex: 3,
          child: _buildDetailPanel(canComplete),
        ),
      ],
    );
  }

  Widget _buildDetailPanel(bool canComplete) {
    if (_selectedSchedule == null) {
      return Container(
        color: AppColors.background,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.temple_hindu_outlined,
                size: 64,
                color: AppColors.textHint,
              ),
              SizedBox(height: 16),
              Text(
                'Select a pooja to view details',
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

    final schedule = _selectedSchedule!;

    return Container(
      color: AppColors.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: schedule.isCompleted
                        ? AppColors.success.withOpacity(0.1)
                        : AppColors.warning.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    schedule.isCompleted
                        ? Icons.check_circle
                        : Icons.schedule,
                    size: 32,
                    color: schedule.isCompleted
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        schedule.poojaName,
                        style: AppTextStyles.headline3,
                      ),
                      if (schedule.deityName != null)
                        Text(
                          schedule.deityName!,
                          style: AppTextStyles.subtitle2,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            // Devotee details
            _DetailSection(
              title: 'Devotee Details',
              children: [
                _DetailRow(label: 'Name', value: schedule.beneficiaryName),
                if (schedule.nakshathra != null)
                  _DetailRow(label: 'Nakshatra', value: schedule.nakshathra!),
                if (schedule.gotra != null)
                  _DetailRow(label: 'Gotra', value: schedule.gotra!),
              ],
            ),

            const SizedBox(height: 16),

            // Booking details
            _DetailSection(
              title: 'Booking Details',
              children: [
                if (schedule.bookingReference != null)
                  _DetailRow(
                    label: 'Booking No',
                    value: schedule.bookingReference!,
                  ),
                _DetailRow(
                  label: 'Scheduled Date',
                  value: Formatters.date(schedule.scheduledDate),
                ),
                if (schedule.scheduledTime != null)
                  _DetailRow(label: 'Time', value: schedule.scheduledTime!),
              ],
            ),

            const SizedBox(height: 16),

            // Status
            _DetailSection(
              title: 'Status',
              children: [
                _DetailRow(
                  label: 'Status',
                  value: schedule.isCompleted ? 'Completed' : 'Pending',
                  valueColor:
                      schedule.isCompleted ? AppColors.success : AppColors.warning,
                ),
                if (schedule.isCompleted && schedule.completedByName != null)
                  _DetailRow(
                    label: 'Completed By',
                    value: schedule.completedByName!,
                  ),
                if (schedule.isCompleted && schedule.completedAt != null)
                  _DetailRow(
                    label: 'Completed At',
                    value: Formatters.dateTime(schedule.completedAt!),
                  ),
              ],
            ),

            const SizedBox(height: 24),

            // Action button
            if (!schedule.isCompleted && canComplete)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _completePooja(schedule),
                  icon: const Icon(Icons.check_circle),
                  label: const Text('Mark as Completed'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendar() {
    return TableCalendar(
      firstDay: DateTime.now().subtract(const Duration(days: 365)),
      lastDay: DateTime.now().add(const Duration(days: 365)),
      focusedDay: _focusedDay,
      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
      calendarFormat: _calendarFormat,
      startingDayOfWeek: StartingDayOfWeek.monday,
      headerStyle: const HeaderStyle(
        formatButtonVisible: true,
        titleCentered: true,
        formatButtonShowsNext: false,
      ),
      calendarStyle: CalendarStyle(
        selectedDecoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
        todayDecoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.3),
          shape: BoxShape.circle,
        ),
      ),
      onDaySelected: (selectedDay, focusedDay) {
        setState(() {
          _selectedDay = selectedDay;
          _focusedDay = focusedDay;
          _selectedSchedule = null;
        });
        context.read<DailyPoojaBloc>().add(ChangePoojaDate(selectedDay));
      },
      onFormatChanged: (format) {
        setState(() => _calendarFormat = format);
      },
      onPageChanged: (focusedDay) {
        _focusedDay = focusedDay;
      },
    );
  }

  Widget _buildStatsBar() {
    return BlocBuilder<DailyPoojaBloc, DailyPoojaState>(
      builder: (context, state) {
        if (state is DailyPoojaLoaded) {
          return _StatsBar(stats: state.stats);
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildScheduleList(bool canComplete) {
    return BlocConsumer<DailyPoojaBloc, DailyPoojaState>(
      listener: (context, state) {
        if (state is DailyPoojaLoaded && state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.error!),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is DailyPoojaLoading) {
          return const ListShimmer();
        }

        if (state is DailyPoojaError) {
          return ErrorState(
            message: state.message,
            onRetry: () {
              context.read<DailyPoojaBloc>().add(LoadDailyPoojas());
            },
          );
        }

        if (state is DailyPoojaLoaded) {
          if (state.schedules.isEmpty) {
            return EmptyState(
              icon: Icons.temple_hindu,
              title: 'No poojas scheduled',
              subtitle:
                  'There are no poojas scheduled for ${Formatters.date(state.date)}',
            );
          }

          return Stack(
            children: [
              RefreshIndicator(
                onRefresh: () async {
                  context.read<DailyPoojaBloc>().add(RefreshDailyPoojas());
                  await context
                      .read<DailyPoojaBloc>()
                      .stream
                      .firstWhere(
                        (s) => s is DailyPoojaLoaded || s is DailyPoojaError,
                      );
                },
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.groups.length,
                  itemBuilder: (context, index) {
                    return _PoojaGroupCard(
                      group: state.groups[index],
                      selectedIds: state.selectedIds,
                      canComplete: canComplete,
                      selectedScheduleId: _selectedSchedule?.id,
                      onScheduleTap: (schedule) {
                        setState(() {
                          _selectedSchedule = schedule;
                        });
                      },
                    );
                  },
                ),
              ),
              if (state.isProcessing)
                Container(
                  color: Colors.black26,
                  child: const Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
            ],
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  void _showBatchCompleteDialog(BuildContext context, int count) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Complete Selected Poojas'),
        content: Text(
          'Are you sure you want to mark $count pooja(s) as completed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<DailyPoojaBloc>().add(BatchCompletePoojas());
            },
            child: const Text('Complete'),
          ),
        ],
      ),
    );
  }

  void _completePooja(DailyPoojaScheduleModel schedule) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Complete Pooja'),
        content: Text(
          'Mark pooja for "${schedule.beneficiaryName}" as completed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<DailyPoojaBloc>().add(CompleteSinglePooja(schedule.id));
              setState(() {
                _selectedSchedule = null;
              });
            },
            child: const Text('Complete'),
          ),
        ],
      ),
    );
  }

  Future<void> _printDailyList(BuildContext context, DailyPoojaLoaded state) async {
    final printerService = GetIt.instance<PrinterService>();

    if (!printerService.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Printer not connected. Go to Settings to connect.'),
          backgroundColor: AppColors.warning,
          action: SnackBarAction(
            label: 'Settings',
            onPressed: () {
              // Navigate to printer settings
              Navigator.pushNamed(context, '/settings/printer');
            },
          ),
        ),
      );
      return;
    }

    // Get temple name from auth
    final user = context.read<AuthBloc>().currentUser;
    final templeName = user?.temple?.name ?? 'Temple';

    // Generate receipt
    final receipt = DailyPoojaListReceipt(
      schedules: state.schedules,
      groups: state.groups,
      stats: state.stats,
      date: state.date,
      templeName: templeName,
    );

    final bytes = receipt.generate();
    final success = await printerService.printBytes(bytes);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Daily list printed successfully'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to print. Check printer connection.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}

class _StatsBar extends StatelessWidget {
  final DailyPoojaStatsModel stats;

  const _StatsBar({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: AppColors.surfaceVariant,
      child: Row(
        children: [
          _StatItem(
            label: 'Total',
            value: stats.total.toString(),
            color: AppColors.textPrimary,
          ),
          const SizedBox(width: 24),
          _StatItem(
            label: 'Completed',
            value: stats.completed.toString(),
            color: AppColors.success,
          ),
          const SizedBox(width: 24),
          _StatItem(
            label: 'Pending',
            value: stats.pending.toString(),
            color: AppColors.warning,
          ),
          const Spacer(),
          SizedBox(
            width: 50,
            height: 50,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: stats.progress,
                  strokeWidth: 4,
                  backgroundColor: AppColors.divider,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.success),
                ),
                Text(
                  '${(stats.progress * 100).round()}%',
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        Text(
          value,
          style: AppTextStyles.subtitle1.copyWith(color: color),
        ),
      ],
    );
  }
}

class _PoojaGroupCard extends StatelessWidget {
  final PoojaGroup group;
  final Set<int> selectedIds;
  final bool canComplete;
  final int? selectedScheduleId;
  final ValueChanged<DailyPoojaScheduleModel>? onScheduleTap;

  const _PoojaGroupCard({
    required this.group,
    required this.selectedIds,
    required this.canComplete,
    this.selectedScheduleId,
    this.onScheduleTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  group.poojaName,
                  style: AppTextStyles.subtitle1,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: group.isAllCompleted
                      ? AppColors.success.withOpacity(0.1)
                      : AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${group.completedCount}/${group.totalCount}',
                  style: AppTextStyles.caption.copyWith(
                    color: group.isAllCompleted
                        ? AppColors.success
                        : AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          children: group.deityGroups.map((deityGroup) {
            return _DeityGroupTile(
              deityGroup: deityGroup,
              selectedIds: selectedIds,
              canComplete: canComplete,
              selectedScheduleId: selectedScheduleId,
              onScheduleTap: onScheduleTap,
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _DeityGroupTile extends StatelessWidget {
  final DeityGroup deityGroup;
  final Set<int> selectedIds;
  final bool canComplete;
  final int? selectedScheduleId;
  final ValueChanged<DailyPoojaScheduleModel>? onScheduleTap;

  const _DeityGroupTile({
    required this.deityGroup,
    required this.selectedIds,
    required this.canComplete,
    this.selectedScheduleId,
    this.onScheduleTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (deityGroup.deityName != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                const Icon(Icons.brightness_5,
                    size: 16, color: AppColors.secondary),
                const SizedBox(width: 4),
                Text(
                  deityGroup.deityName!,
                  style: AppTextStyles.subtitle2.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
        ...deityGroup.schedules.map((schedule) {
          return _ScheduleTile(
            schedule: schedule,
            isSelected: selectedIds.contains(schedule.id),
            isHighlighted: selectedScheduleId == schedule.id,
            canComplete: canComplete,
            onTap: onScheduleTap != null ? () => onScheduleTap!(schedule) : null,
          );
        }),
      ],
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  final DailyPoojaScheduleModel schedule;
  final bool isSelected;
  final bool isHighlighted;
  final bool canComplete;
  final VoidCallback? onTap;

  const _ScheduleTile({
    required this.schedule,
    required this.isSelected,
    required this.canComplete,
    this.isHighlighted = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isHighlighted ? AppColors.primary.withOpacity(0.08) : null,
      child: ListTile(
        onTap: onTap,
        leading: schedule.isCompleted
            ? const Icon(Icons.check_circle, color: AppColors.success)
            : canComplete
                ? Checkbox(
                    value: isSelected,
                    onChanged: (_) {
                      context
                          .read<DailyPoojaBloc>()
                          .add(TogglePoojaSelection(schedule.id));
                    },
                  )
                : const Icon(Icons.schedule, color: AppColors.warning),
        title: Text(
          schedule.beneficiaryName,
          style: AppTextStyles.body1.copyWith(
            decoration: schedule.isCompleted
                ? TextDecoration.lineThrough
                : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (schedule.nakshathra != null || schedule.gotra != null)
              Text(
                [
                  if (schedule.nakshathra != null) schedule.nakshathra,
                  if (schedule.gotra != null) schedule.gotra,
                ].join(' • '),
                style: AppTextStyles.caption,
              ),
            if (schedule.isCompleted && schedule.completedByName != null)
              Text(
                'Completed by ${schedule.completedByName}',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.success,
                ),
              ),
          ],
        ),
        trailing: !schedule.isCompleted && canComplete && onTap == null
            ? IconButton(
                icon: const Icon(Icons.check_circle_outline),
                color: AppColors.primary,
                onPressed: () {
                  _showCompleteDialog(context, schedule);
                },
              )
            : isHighlighted
                ? const Icon(Icons.chevron_right)
                : null,
      ),
    );
  }

  void _showCompleteDialog(
      BuildContext context, DailyPoojaScheduleModel schedule) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Complete Pooja'),
        content: Text(
          'Mark pooja for "${schedule.beneficiaryName}" as completed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context
                  .read<DailyPoojaBloc>()
                  .add(CompleteSinglePooja(schedule.id));
            },
            child: const Text('Complete'),
          ),
        ],
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _DetailSection({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTextStyles.subtitle2.copyWith(
            color: AppColors.textHint,
          ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppTextStyles.body2,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.body1.copyWith(
                color: valueColor,
                fontWeight: valueColor != null ? FontWeight.w600 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
