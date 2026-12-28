import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/employee_model.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/employee/employee_cubits.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/paged_list_view.dart';
import '../../widgets/employee/employee_widgets.dart';
import '../../widgets/spend/spend_widgets.dart';

/// Employee Management, matching the web EmployeeList: stats, search,
/// add, edit, activate/deactivate, and the way to Salaries and Other
/// Payments.
class EmployeeListPage extends StatefulWidget {
  const EmployeeListPage({super.key});

  @override
  State<EmployeeListPage> createState() => _EmployeeListPageState();
}

class _EmployeeListPageState extends State<EmployeeListPage> {
  static const _path = '/settings/employees';

  final _search = TextEditingController();
  Timer? _debounce;

  EmployeeListCubit get _list => context.read<EmployeeListCubit>();
  EmployeeStatsCubit get _stats => context.read<EmployeeStatsCubit>();

  @override
  void initState() {
    super.initState();
    _list.load();
    _stats.refresh();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      final query = value.trim();
      _list.applyFilters(query.isEmpty ? null : query);
    });
  }

  /// Every screen opened from here can change the list or the stats.
  Future<void> _open(String path) async {
    await context.push('$_path/$path');
    if (!mounted) return;
    _list.load(silent: true);
    _stats.refresh();
  }

  Future<void> _toggle(EmployeeModel employee) async {
    await _list.toggleActive(employee);
    if (mounted) _stats.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;
    final canCreate = user?.hasPermission('employees.create') ?? false;
    final canUpdate = user?.hasPermission('employees.update') ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Employees'),
        actions: [
          if (canCreate)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton.icon(
                onPressed: () => _open('new'),
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ),
        ],
      ),
      body: PagedListView<EmployeeListCubit, EmployeeModel, String?>(
        onRefresh: _stats.refresh,
        header: (_) => [
          BlocBuilder<EmployeeStatsCubit, EmployeeStats?>(
            builder: (context, stats) => stats == null
                ? const SizedBox.shrink()
                : EmployeeStatCards(
                    stats: [
                      EmployeeStat(
                        label: 'Active Employees',
                        value: '${stats.activeEmployees}',
                        color: AppColors.info,
                      ),
                      EmployeeStat(
                        label: 'Monthly Salary',
                        value: Formatters.currency(stats.monthlySalary),
                        color: AppColors.success,
                      ),
                      EmployeeStat(
                        label: 'Pending Salaries',
                        value: '${stats.pendingSalaries}',
                        caption: 'this month',
                        color: stats.pendingSalaries > 0
                            ? AppColors.error
                            : AppColors.textPrimary,
                      ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _open('salaries'),
                    icon: const Icon(Icons.currency_rupee, size: 18),
                    label: const Text('Salaries'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _open('payments'),
                    child: const Text('Other Payments'),
                  ),
                ),
              ],
            ),
          ),
          SpendSearchBar(
            controller: _search,
            hint: 'Search employees...',
            onChanged: _onSearchChanged,
          ),
        ],
        emptyBuilder: (state) => EmptyState(
          icon: Icons.badge_outlined,
          title: 'No employees found',
          subtitle: state.filters == null ? null : 'Try a different search',
          actionLabel:
              state.filters == null && canCreate ? 'Add Employee' : null,
          onAction: () => _open('new'),
        ),
        itemBuilder: (employee) => _EmployeeCard(
          employee: employee,
          onEdit: canUpdate ? () => _open('${employee.id}/edit') : null,
          onToggle: canUpdate ? () => _toggle(employee) : null,
        ),
      ),
    );
  }
}

class _EmployeeCard extends StatelessWidget {
  final EmployeeModel employee;
  final VoidCallback? onEdit;
  final VoidCallback? onToggle;

  const _EmployeeCard({required this.employee, this.onEdit, this.onToggle});

  @override
  Widget build(BuildContext context) {
    final active = employee.isActive;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primary.withOpacity(0.1),
                    child: const Icon(Icons.person, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(employee.name, style: AppTextStyles.subtitle1),
                        Text(
                          '${employee.designation}  •  ${employee.employeeCode}',
                          style: AppTextStyles.caption,
                        ),
                        Text(
                          [
                            employee.contactNumber,
                            if (employee.email != null) employee.email!,
                          ].join('  •  '),
                          style: AppTextStyles.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          Formatters.currency(employee.basicSalary),
                          style: AppTextStyles.body2.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SpendChip(
                          active ? 'Active' : 'Inactive',
                          color: active
                              ? AppColors.success
                              : AppColors.textSecondary,
                        ),
                        if (employee.isAppUser)
                          const SpendChip('App User', color: AppColors.purple),
                      ],
                    ),
                  ),
                  if (onEdit != null)
                    IconButton(
                      tooltip: 'Edit',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  if (onToggle != null)
                    IconButton(
                      tooltip: active ? 'Deactivate' : 'Activate',
                      onPressed: onToggle,
                      icon: Icon(
                        active
                            ? Icons.block_outlined
                            : Icons.check_circle_outline,
                        color: active ? AppColors.error : AppColors.success,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
