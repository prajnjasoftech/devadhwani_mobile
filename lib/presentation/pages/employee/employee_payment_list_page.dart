import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/employee_model.dart';
import '../../../data/models/spend_shared.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/common/loadable_cubit.dart';
import '../../bloc/employee/employee_cubits.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/paged_list_view.dart';
import '../../widgets/employee/employee_widgets.dart';
import '../../widgets/spend/spend_widgets.dart';

/// Other Payments, matching the web EmployeePaymentList: bonus, advance,
/// reimbursement, incentive and other payments to employees.
class EmployeePaymentListPage extends StatefulWidget {
  const EmployeePaymentListPage({super.key});

  @override
  State<EmployeePaymentListPage> createState() =>
      _EmployeePaymentListPageState();
}

class _EmployeePaymentListPageState extends State<EmployeePaymentListPage> {
  static const _path = '/settings/employees/payments';

  EmployeePaymentListCubit get _list =>
      context.read<EmployeePaymentListCubit>();
  EmployeePaymentStatsCubit get _stats =>
      context.read<EmployeePaymentStatsCubit>();
  LoadableCubit<List<NamedLookup>> get _employees =>
      context.read<LoadableCubit<List<NamedLookup>>>();

  @override
  void initState() {
    super.initState();
    _list.load();
    _stats.refresh();
    _employees.refresh();
  }

  Future<void> _open(String path) async {
    await context.push('$_path/$path');
    if (!mounted) return;
    _list.load(silent: true);
    _stats.refresh();
  }

  Future<void> _delete(EmployeePaymentModel payment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Payment'),
        content: Text(
          'Delete the ${Formatters.currency(payment.amount)} '
          '${payment.typeLabel.toLowerCase()} payment to '
          '${payment.employeeName}?\n\n'
          'The amount is not returned to the account: its balance and '
          'ledger entry stay as they are.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await _list.delete(payment);
    if (deleted && mounted) _stats.refresh();
  }

  void _showFilters() {
    final employees = _employees.state ?? const <NamedLookup>[];
    final current = _list.state.filters;
    var employeeId = current.employeeId;
    var type = current.paymentType;
    var from = current.dateFrom;
    var to = current.dateTo;
    showSpendFilterSheet(
      context: context,
      onClear: () => _list.applyFilters(const EmployeePaymentFilters()),
      onApply: () => _list.applyFilters(
        EmployeePaymentFilters(
          employeeId: employeeId,
          paymentType: type,
          dateFrom: from,
          dateTo: to,
        ),
      ),
      builder: (context, setSheet) => Column(
        children: [
          LookupDropdown(
            label: 'Employee',
            allLabel: 'All Employees',
            items: employees,
            value: employeeId,
            onChanged: (id) => setSheet(() => employeeId = id),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            value: type,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Type'),
            items: [
              const DropdownMenuItem(value: null, child: Text('All Types')),
              for (final entry in employeePaymentTypes.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: (value) => setSheet(() => type = value),
          ),
          const SizedBox(height: 12),
          SpendDateField(
            label: 'From Date',
            value: from,
            onChanged: (d) => setSheet(() => from = d),
          ),
          const SizedBox(height: 12),
          SpendDateField(
            label: 'To Date',
            value: to,
            onChanged: (d) => setSheet(() => to = d),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().currentUser;
    final canCreate = user?.hasPermission('employees.create') ?? false;
    final canUpdate = user?.hasPermission('employees.update') ?? false;
    final canDelete = user?.hasPermission('employees.delete') ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Other Payments'),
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
      body: PagedListView<EmployeePaymentListCubit, EmployeePaymentModel,
          EmployeePaymentFilters>(
        onRefresh: _stats.refresh,
        header: (state) => [
          BlocBuilder<EmployeePaymentStatsCubit, EmployeePaymentStats?>(
            builder: (context, stats) => stats == null
                ? const SizedBox.shrink()
                : EmployeeStatCards(
                    minCardWidth: 140,
                    stats: [
                      EmployeeStat(
                        label: 'This Month Total',
                        value: Formatters.currency(stats.total),
                      ),
                      for (final entry in employeePaymentTypes.entries)
                        if (entry.key != 'other')
                          EmployeeStat(
                            label: entry.value,
                            value: Formatters.currency(
                              stats.byType[entry.key] ?? 0,
                            ),
                            color: employeePaymentTypeColor(entry.key),
                          ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Align(
              alignment: Alignment.centerRight,
              child: Badge(
                isLabelVisible: state.filters.activeCount > 0,
                label: Text('${state.filters.activeCount}'),
                child: OutlinedButton.icon(
                  onPressed: _showFilters,
                  icon: const Icon(Icons.filter_list),
                  label: const Text('Filters'),
                ),
              ),
            ),
          ),
        ],
        emptyBuilder: (state) {
          final filtered = state.filters.activeCount > 0;
          return EmptyState(
            icon: Icons.card_giftcard_outlined,
            title: 'No payments found',
            subtitle: filtered ? 'Try different filters' : null,
            actionLabel: !filtered && canCreate ? 'Add Payment' : null,
            onAction: () => _open('new'),
          );
        },
        itemBuilder: (payment) => _PaymentCard(
          payment: payment,
          onEdit: canUpdate ? () => _open('${payment.id}/edit') : null,
          onDelete: canDelete ? () => _delete(payment) : null,
        ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final EmployeePaymentModel payment;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _PaymentCard({required this.payment, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          payment.employeeName,
                          style: AppTextStyles.subtitle1,
                        ),
                        Text(
                          '${payment.employeeCode}  •  '
                          '${formatSpendDate(payment.paymentDate)}',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    Formatters.currency(payment.amount),
                    style: AppTextStyles.subtitle1.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                payment.description,
                style: AppTextStyles.body2,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SpendChip(
                          payment.typeLabel,
                          color: employeePaymentTypeColor(payment.paymentType),
                        ),
                        Text(
                          [
                            SpendPaymentMethod.label(payment.paymentMethod),
                            if (payment.accountName != null)
                              'via ${payment.accountName}',
                            if (payment.referenceNumber != null)
                              payment.referenceNumber!,
                          ].join('  •  '),
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  if (onEdit != null)
                    IconButton(
                      tooltip: 'Edit',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  if (onDelete != null)
                    IconButton(
                      tooltip: 'Delete',
                      onPressed: onDelete,
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.error,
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
