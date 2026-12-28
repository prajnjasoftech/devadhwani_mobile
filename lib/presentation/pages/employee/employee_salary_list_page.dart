import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/employee_model.dart';
import '../../../data/models/spend_shared.dart';
import '../../../domain/repositories/lookup_repository.dart';
import '../../../injection_container.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/employee/employee_cubits.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/paged_list_view.dart';
import '../../widgets/employee/employee_widgets.dart';
import '../../widgets/spend/spend_widgets.dart';

/// Salary Management, matching the web EmployeeSalaryList: the salaries
/// of one month, generate them for all active employees, and pay them.
class EmployeeSalaryListPage extends StatefulWidget {
  const EmployeeSalaryListPage({super.key});

  @override
  State<EmployeeSalaryListPage> createState() => _EmployeeSalaryListPageState();
}

class _EmployeeSalaryListPageState extends State<EmployeeSalaryListPage> {
  bool _busy = false;

  SalaryListCubit get _list => context.read<SalaryListCubit>();

  @override
  void initState() {
    super.initState();
    _list.load();
  }

  void _setMonth(DateTime month) => _list.applyFilters(
        SalaryFilters(month: month, status: _list.state.filters.status),
      );

  Future<void> _pickMonth(DateTime current) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      helpText: 'Select any day in the month',
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5, 12, 31),
      initialDatePickerMode: DatePickerMode.year,
    );
    if (picked != null && mounted) _setMonth(picked);
  }

  Future<void> _generate() async {
    final month = Formatters.monthYear(_list.state.filters.month);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Generate Salaries'),
        content: Text(
          'Create $month salary entries for all active employees? '
          'Employees who already have one are skipped.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Generate'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    await _list.generate();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _pay(EmployeeSalaryModel salary) async {
    if (_busy) return;
    setState(() => _busy = true);
    // Fresh balances: each payment changes them.
    final result = await sl<LookupRepository>().getAccounts();
    if (!mounted) return;
    setState(() => _busy = false);
    final messenger = ScaffoldMessenger.of(context);
    final accounts = result.fold(
      (failure) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(failure.message),
            backgroundColor: AppColors.error,
          ),
        );
        return null;
      },
      (accounts) => accounts,
    );
    if (accounts == null) return;
    final paid = await showPaySalaryDialog(
      context: context,
      salary: salary,
      accounts: accounts,
      onSubmit: (request) => _list.pay(salary, request),
    );
    if (paid == true) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Salary paid successfully')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;
    final canCreate = user?.hasPermission('employees.create') ?? false;
    final canUpdate = user?.hasPermission('employees.update') ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Salaries')),
      body: PagedListView<SalaryListCubit, EmployeeSalaryModel, SalaryFilters>(
        header: (state) => _header(state.filters, canCreate: canCreate),
        emptyBuilder: (state) => EmptyState(
          icon: Icons.payments_outlined,
          title: 'No salaries found',
          subtitle: state.filters.status != null
              ? 'Try a different month or status'
              : (canCreate
                  ? 'Generate the salaries for this month'
                  : 'None generated for this month'),
        ),
        itemBuilder: (salary) => _SalaryCard(
          salary: salary,
          onPay: canUpdate && salary.isPending && !_busy
              ? () => _pay(salary)
              : null,
        ),
      ),
    );
  }

  List<Widget> _header(SalaryFilters filters, {required bool canCreate}) {
    final month = filters.month;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Previous month',
              onPressed: () => _setMonth(DateTime(month.year, month.month - 1)),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: () => _pickMonth(month),
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(Formatters.monthYear(month)),
              ),
            ),
            IconButton(
              tooltip: 'Next month',
              onPressed: () => _setMonth(DateTime(month.year, month.month + 1)),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Wrap(
          spacing: 8,
          children: [
            for (final (label, status) in const [
              ('All', null),
              ('Pending', 'pending'),
              ('Paid', 'paid'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: filters.status == status,
                onSelected: (_) => _list.applyFilters(
                  SalaryFilters(month: month, status: status),
                ),
              ),
          ],
        ),
      ),
      if (canCreate)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _generate,
            icon: const Icon(Icons.payments_outlined),
            label: Text('Generate for ${Formatters.monthYear(month)}'),
          ),
        ),
    ];
  }
}

class _SalaryCard extends StatelessWidget {
  final EmployeeSalaryModel salary;
  final VoidCallback? onPay;

  const _SalaryCard({required this.salary, this.onPay});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(salary.employeeName, style: AppTextStyles.subtitle1),
                      Text(
                        [salary.employeeCode, salary.designation]
                            .where((s) => s.isNotEmpty)
                            .join('  •  '),
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  Formatters.currency(salary.netSalary),
                  style: AppTextStyles.subtitle1.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  'Basic ${Formatters.currency(salary.basicSalary)}',
                  style: AppTextStyles.caption,
                ),
                Text(
                  'Allowances +${Formatters.currency(salary.allowances)}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.success,
                  ),
                ),
                Text(
                  'Deductions -${Formatters.currency(salary.deductions)}',
                  style: AppTextStyles.caption.copyWith(color: AppColors.error),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SpendStatusBadge(salary.paymentStatus),
                const SizedBox(width: 8),
                Expanded(
                  child: salary.isPaid
                      ? Text(
                          [
                            if (salary.paymentDate != null)
                              formatSpendDate(salary.paymentDate!),
                            'via ${SpendPaymentMethod.label(salary.paymentMethod)}',
                          ].join('  •  '),
                          style: AppTextStyles.caption,
                        )
                      : const SizedBox.shrink(),
                ),
                if (onPay != null)
                  FilledButton(onPressed: onPay, child: const Text('Pay')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
