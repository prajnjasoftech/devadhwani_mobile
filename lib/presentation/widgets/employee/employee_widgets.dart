import 'package:flutter/material.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/employee_model.dart';
import '../../../data/models/lookup_models.dart';
import '../../../data/models/spend_shared.dart';
import '../spend/spend_widgets.dart';

/// Widgets shared by the Employees, Salaries and Other Payments screens.

/// Methods the employee endpoints accept. The web also offers Card, but
/// the API rejects it, so it is left out here.
List<String> employeePaymentMethods(List<AccountModel> accounts) =>
    spendPaymentMethods(
      accounts,
      extra: const [SpendPaymentMethod.bankTransfer, SpendPaymentMethod.cheque],
    ).where((m) => m != SpendPaymentMethod.card).toList();

Color employeePaymentTypeColor(String type) => switch (type) {
      'bonus' => AppColors.success,
      'advance' => AppColors.info,
      'reimbursement' => AppColors.purple,
      'incentive' => AppColors.amber,
      _ => AppColors.textSecondary,
    };

class EmployeeStat {
  final String label;
  final String value;
  final String? caption;
  final Color color;

  const EmployeeStat({
    required this.label,
    required this.value,
    this.caption,
    this.color = AppColors.textPrimary,
  });
}

/// Stats cards, wrapping to more rows when the screen is narrow.
class EmployeeStatCards extends StatelessWidget {
  final List<EmployeeStat> stats;

  /// Narrowest a card may get before the row wraps.
  final double minCardWidth;

  const EmployeeStatCards({
    super.key,
    required this.stats,
    this.minCardWidth = 100,
  });

  @override
  Widget build(BuildContext context) {
    const gap = 12.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final perRow = ((constraints.maxWidth + gap) / (minCardWidth + gap))
              .floor()
              .clamp(1, stats.length);
          final width = (constraints.maxWidth - gap * (perRow - 1)) / perRow;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final stat in stats)
                SizedBox(width: width.floorToDouble(), child: _card(stat)),
            ],
          );
        },
      ),
    );
  }

  Widget _card(EmployeeStat stat) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(
          children: [
            Text(
              stat.label,
              style: AppTextStyles.caption,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                stat.value,
                style: AppTextStyles.subtitle1.copyWith(
                  color: stat.color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(stat.caption ?? '', style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}

/// Method, account and reference number of a payment being made.
class PaymentSourceFields extends StatelessWidget {
  final List<AccountModel> accounts;
  final String method;
  final int? accountId;
  final TextEditingController reference;
  final bool enabled;
  final Map<String, String> errors;

  /// Called with the method and the account it pre-selects.
  final void Function(String method, int? accountId) onChanged;

  const PaymentSourceFields({
    super.key,
    required this.accounts,
    required this.method,
    required this.accountId,
    required this.reference,
    required this.enabled,
    required this.onChanged,
    this.errors = const {},
  });

  @override
  Widget build(BuildContext context) {
    final options = accountsForSpendMethod(accounts, method);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          value: method,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Payment Method *',
            errorText: errors['payment_method'],
          ),
          items: [
            for (final m in employeePaymentMethods(accounts))
              DropdownMenuItem(
                value: m,
                child: Text(SpendPaymentMethod.label(m)),
              ),
          ],
          onChanged: enabled
              ? (m) => onChanged(m!, defaultSpendAccount(accounts, m))
              : null,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          // Rebuild when the method changes the choices.
          key: ValueKey('account-$method'),
          value: options.any((a) => a.id == accountId) ? accountId : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Account *',
            errorText: errors['account_id'],
          ),
          items: [
            for (final a in options)
              DropdownMenuItem(
                value: a.id,
                child: Text(
                  accountOptionLabel(a),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: enabled ? (id) => onChanged(method, id) : null,
          validator: (id) => id == null ? 'Please select an account' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: reference,
          enabled: enabled,
          maxLength: 100,
          decoration: InputDecoration(
            labelText: 'Reference Number',
            hintText: 'Transaction ID / Cheque No.',
            counterText: '',
            errorText: errors['reference_number'],
          ),
        ),
      ],
    );
  }
}

/// The web "Pay Salary" modal. [onSubmit] returns an error message, or
/// null when the salary was paid (the dialog then closes with true).
Future<bool?> showPaySalaryDialog({
  required BuildContext context,
  required EmployeeSalaryModel salary,
  required List<AccountModel> accounts,
  required Future<String?> Function(SalaryPaymentRequest request) onSubmit,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PaySalaryDialog(
      salary: salary,
      accounts: accounts,
      onSubmit: onSubmit,
    ),
  );
}

class _PaySalaryDialog extends StatefulWidget {
  final EmployeeSalaryModel salary;
  final List<AccountModel> accounts;
  final Future<String?> Function(SalaryPaymentRequest request) onSubmit;

  const _PaySalaryDialog({
    required this.salary,
    required this.accounts,
    required this.onSubmit,
  });

  @override
  State<_PaySalaryDialog> createState() => _PaySalaryDialogState();
}

class _PaySalaryDialogState extends State<_PaySalaryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reference = TextEditingController();
  DateTime _date = DateTime.now();
  String _method = SpendPaymentMethod.cash;
  late int? _accountId = defaultSpendAccount(widget.accounts, _method);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final reference = _reference.text.trim();
    final error = await widget.onSubmit(
      SalaryPaymentRequest(
        paymentDate: _date,
        paymentMethod: _method,
        accountId: _accountId!,
        referenceNumber: reference.isEmpty ? null : reference,
      ),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final salary = widget.salary;
    return PopScope(
      // Don't lose track of a payment that is being sent.
      canPop: !_saving,
      child: AlertDialog(
        title: const Text('Pay Salary'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          salary.employeeName,
                          style: AppTextStyles.subtitle1,
                        ),
                        Text(salary.period, style: AppTextStyles.body2),
                        const SizedBox(height: 4),
                        Text(
                          Formatters.currency(salary.netSalary),
                          style: AppTextStyles.headline3.copyWith(
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SpendDateField(
                    label: 'Payment Date *',
                    value: _date,
                    clearable: false,
                    enabled: !_saving,
                    onChanged: (d) => setState(() => _date = d ?? _date),
                  ),
                  const SizedBox(height: 16),
                  PaymentSourceFields(
                    accounts: widget.accounts,
                    method: _method,
                    accountId: _accountId,
                    reference: _reference,
                    enabled: !_saving,
                    onChanged: (method, accountId) => setState(() {
                      _method = method;
                      _accountId = accountId;
                    }),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Confirm Payment'),
          ),
        ],
      ),
    );
  }
}

/// Full-width save button of the forms, with a spinner while saving.
class SubmitButton extends StatelessWidget {
  final String label;
  final bool saving;
  final VoidCallback onPressed;

  const SubmitButton({
    super.key,
    required this.label,
    required this.saving,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: saving ? null : onPressed,
        child: saving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(label),
      ),
    );
  }
}
