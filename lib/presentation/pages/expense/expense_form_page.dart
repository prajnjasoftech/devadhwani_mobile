import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/expense_model.dart';
import '../../../data/models/spend_shared.dart';
import '../../../domain/repositories/expense_repository.dart';
import '../../../injection_container.dart';
import '../../bloc/common/entity_form_cubit.dart';
import '../../bloc/common/spend_form_cubit.dart';
import '../../bloc/expense/expense_cubits.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/spend/spend_widgets.dart';

typedef _Cubit = SpendFormCubit<ExpenseModel>;
typedef _State = SpendFormState<ExpenseModel>;

/// New / Edit Expense, matching the web ExpenseForm: category (with
/// "+ Add New"), paid to and description, then amount and payment.
class ExpenseFormPage extends StatefulWidget {
  const ExpenseFormPage({super.key});

  @override
  State<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends State<ExpenseFormPage> {
  int _generation = 0;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<_Cubit>();

    return BlocConsumer<_Cubit, _State>(
      listenWhen: (p, c) =>
          (c.status == EntityFormStatus.saved &&
              p.status != EntityFormStatus.saved) ||
          (c.error != null &&
              c.status == EntityFormStatus.ready &&
              p.status == EntityFormStatus.saving),
      listener: (context, state) async {
        final messenger = ScaffoldMessenger.of(context);
        if (state.status != EntityFormStatus.saved) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(state.error!),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }
        if (cubit.isEdit) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Expense updated successfully')),
          );
          Navigator.of(context).pop(true);
          return;
        }
        final another = await showRecordedDialog(
          context: context,
          title: 'Expense Recorded Successfully!',
          number: state.entity?.expenseNumber ?? '',
        );
        if (!context.mounted) return;
        if (another == true) {
          setState(() => _generation++);
          cubit.startAnother();
        } else {
          Navigator.of(context).pop(true);
        }
      },
      buildWhen: (p, c) => _section(p.status) != _section(c.status),
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: Text(cubit.isEdit ? 'Edit Expense' : 'New Expense'),
          ),
          body: switch (_section(state.status)) {
            _Section.loading => const Center(child: CircularProgressIndicator()),
            _Section.error => ErrorState(
                message: state.error ?? 'Failed to fetch expense',
                onRetry: cubit.load,
              ),
            _Section.form => _ExpenseForm(
                key: ValueKey(_generation),
                expense: cubit.isEdit ? state.entity : null,
              ),
          },
        );
      },
    );
  }

  static _Section _section(EntityFormStatus status) => switch (status) {
        EntityFormStatus.loading => _Section.loading,
        EntityFormStatus.loadFailed => _Section.error,
        _ => _Section.form,
      };
}

enum _Section { loading, error, form }

class _ExpenseForm extends StatefulWidget {
  final ExpenseModel? expense;

  const _ExpenseForm({super.key, this.expense});

  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<_ExpenseForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _paidTo;
  late final TextEditingController _description;
  late final TextEditingController _amount;
  late final TextEditingController _paid;
  late final TextEditingController _reference;
  late final TextEditingController _notes;

  late DateTime _date;
  int? _categoryId;
  String _method = SpendPaymentMethod.cash;
  int? _accountId;

  bool get _isEdit => widget.expense != null;

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    _paidTo = TextEditingController(text: e?.paidTo ?? '');
    _description = TextEditingController(text: e?.description ?? '');
    _amount = TextEditingController(text: e == null ? '' : plainAmount(e.amount));
    _paid = TextEditingController(text: '0');
    _reference = TextEditingController(text: e?.referenceNumber ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _date = e?.expenseDate ?? DateTime.now();
    _categoryId = e?.categoryId;
    _accountId =
        defaultSpendAccount(context.read<_Cubit>().state.accounts, _method);
    for (final c in [_amount, _paid]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_paidTo, _description, _amount, _paid, _reference, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _total => double.tryParse(_amount.text) ?? 0;
  double get _paidNow => double.tryParse(_paid.text) ?? 0;

  String? _text(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final repository = sl<ExpenseRepository>();
    final existing = widget.expense;
    final paid = existing?.paidAmount ?? _paidNow;
    final request = ExpenseRequest(
      expenseDate: _date,
      categoryId: _categoryId!,
      description: _description.text.trim(),
      amount: _total,
      paidTo: _text(_paidTo),
      referenceNumber: _text(_reference),
      notes: _text(_notes),
      paymentStatus: paymentStatusFor(paid, _total),
      paidAmount: _isEdit ? null : _paidNow,
      paymentMethod: _isEdit ? null : _method,
      accountId: _isEdit || _paidNow <= 0 ? null : _accountId,
    );
    context.read<_Cubit>().save(
          () => existing == null
              ? repository.createExpense(request)
              : repository.updateExpense(existing.id, request),
        );
  }

  Future<void> _quickAddCategory() {
    final cubit = context.read<_Cubit>();
    return showQuickAddDialog(
      context: context,
      title: 'Add New Category',
      nameLabel: 'Category Name',
      nameHint: 'e.g., Electricity, Salary, etc.',
      withDescription: true,
      onAdd: (name, description) async {
        final result = await cubit.quickAdd(
          expenseCategoriesKey,
          () => sl<ExpenseRepository>().createCategory(name, description),
        );
        return result.fold((error) => error, (item) {
          setState(() => _categoryId = item.id);
          return null;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<_Cubit, _State>(
      builder: (context, state) {
        final saving = state.status == EntityFormStatus.saving;
        final errors = state.fieldErrors;

        return Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SpendSectionTitle('Expense Details'),
              SpendDateField(
                label: 'Expense Date *',
                value: _date,
                clearable: false,
                enabled: !saving,
                lastDate: DateTime.now(),
                onChanged: (d) => setState(() => _date = d ?? _date),
              ),
              const SizedBox(height: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  LookupDropdown(
                    label: 'Category *',
                    icon: Icons.category_outlined,
                    items: state.lookup(expenseCategoriesKey),
                    value: _categoryId,
                    errorText: errors['category_id'],
                    onChanged: saving
                        ? null
                        : (id) => setState(() => _categoryId = id),
                  ),
                  TextButton(
                    onPressed: saving ? null : _quickAddCategory,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('+ Add New'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _paidTo,
                enabled: !saving,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Paid To',
                  hintText: 'Vendor/Person name',
                  prefixIcon: const Icon(Icons.person_outline),
                  errorText: errors['paid_to'],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                enabled: !saving,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Description *',
                  hintText: 'e.g., Electricity bill for March 2026',
                  errorText: errors['description'],
                ),
                validator: (v) {
                  final text = v?.trim() ?? '';
                  if (text.isEmpty) return 'Please enter a description';
                  if (text.length > 500) return 'Must be 500 characters or fewer';
                  return null;
                },
              ),
              const SizedBox(height: 24),
              const SpendSectionTitle('Amount & Payment'),
              TextFormField(
                controller: _amount,
                enabled: !saving,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: amountInputFormatters,
                decoration: InputDecoration(
                  labelText: 'Total Amount *',
                  prefixText: '₹ ',
                  errorText: errors['amount'],
                ),
                validator: (v) {
                  final amount = double.tryParse(v?.trim() ?? '');
                  if (amount == null || amount < 0.01) {
                    return 'Enter an amount above zero';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              if (_isEdit)
                _PaidSummary(
                  paid: widget.expense!.paidAmount,
                  total: _total,
                  account: widget.expense!.accountName,
                )
              else
                ..._buildPaymentFields(state, saving),
              const SizedBox(height: 16),
              TextFormField(
                controller: _reference,
                enabled: !saving,
                decoration: InputDecoration(
                  labelText: 'Reference/Bill Number',
                  hintText: 'Invoice, receipt, or cheque number',
                  errorText: errors['reference_number'],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notes,
                enabled: !saving,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Any additional notes...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: saving ? null : _submit,
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEdit ? 'Update Expense' : 'Save Expense'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildPaymentFields(_State state, bool saving) {
    final accounts = accountsForSpendMethod(state.accounts, _method);
    final methods = spendPaymentMethods(
      state.accounts,
      extra: const [
        SpendPaymentMethod.bankTransfer,
        SpendPaymentMethod.cheque,
        SpendPaymentMethod.other,
      ],
    );
    final balance = _total - _paidNow;
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextFormField(
              controller: _paid,
              enabled: !saving,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: amountInputFormatters,
              decoration: InputDecoration(
                labelText: 'Amount Paid',
                prefixText: '₹ ',
                errorText: state.fieldErrors['paid_amount'],
              ),
              validator: (v) {
                final paid = double.tryParse(v?.trim() ?? '') ?? 0;
                if (paid > _total + 0.001) {
                  return 'Cannot be more than the total';
                }
                return null;
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<String>(
              value: methods.contains(_method) ? _method : methods.first,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Payment Method'),
              items: methods
                  .map(
                    (m) => DropdownMenuItem(
                      value: m,
                      child: Text(SpendPaymentMethod.label(m)),
                    ),
                  )
                  .toList(),
              onChanged: saving
                  ? null
                  : (m) => setState(() {
                        _method = m ?? SpendPaymentMethod.cash;
                        _accountId = defaultSpendAccount(state.accounts, _method);
                      }),
            ),
          ),
        ],
      ),
      if (_paidNow > 0) ...[
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          key: ValueKey(_method),
          value: accounts.any((a) => a.id == _accountId) ? _accountId : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Debit From Account *',
            prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
            errorText: state.fieldErrors['account_id'],
          ),
          items: accounts
              .map(
                (a) => DropdownMenuItem(
                  value: a.id,
                  child: Text(
                    accountOptionLabel(a),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: saving ? null : (id) => setState(() => _accountId = id),
          validator: (id) => id == null ? 'Select an account' : null,
        ),
      ],
      const SizedBox(height: 16),
      AmountBox(
        label: 'Balance',
        amount: balance < 0 ? 0 : balance,
        color: balance > 0 ? AppColors.error : AppColors.success,
      ),
    ];
  }
}

/// Payment as recorded, shown read-only when editing.
class _PaidSummary extends StatelessWidget {
  final double paid;
  final double total;
  final String? account;

  const _PaidSummary({required this.paid, required this.total, this.account});

  @override
  Widget build(BuildContext context) {
    final balance = total - paid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: AmountBox(
                label: 'Amount Paid',
                amount: paid,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AmountBox(
                label: 'Balance',
                amount: balance < 0 ? 0 : balance,
                color: balance > 0 ? AppColors.error : AppColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          [
            if (account != null && paid > 0) 'Paid via $account.',
            'To record a further payment, use Add Payment '
                '(${Formatters.currency(balance < 0 ? 0 : balance)} due).',
          ].join(' '),
          style: AppTextStyles.caption,
        ),
      ],
    );
  }
}
