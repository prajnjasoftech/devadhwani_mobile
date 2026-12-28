import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/lookup_models.dart';
import '../../../data/models/spend_shared.dart';

/// Widgets shared by the Purchases and Expenses screens.

final _displayDate = DateFormat('dd MMM yyyy');

String formatSpendDate(DateTime date) => _displayDate.format(date);

/// 150.0 -> "150", 150.5 -> "150.50"; for pre-filling number fields.
String plainAmount(double value) => value == value.truncate()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(2);

final amountInputFormatters = [
  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
];

/// "pending" / "partial" / "paid", computed the same way as the web forms.
String paymentStatusFor(double paid, double total) {
  if (paid > 0 && paid >= total) return 'paid';
  if (paid > 0) return 'partial';
  return 'pending';
}

// ---------------------------------------------------------------------------
// Accounts by payment method (same rules as the web forms)
// ---------------------------------------------------------------------------

/// Accounts a payment made by [method] can be debited from.
List<AccountModel> accountsForSpendMethod(
  List<AccountModel> accounts,
  String method,
) {
  switch (method) {
    case SpendPaymentMethod.cash:
      return accounts.where((a) => a.accountType == 'cash').toList();
    case SpendPaymentMethod.upi:
      return accounts.where((a) => a.isUpiAccount).toList();
    case SpendPaymentMethod.card:
      return accounts.where((a) => a.isCardAccount).toList();
    default:
      return accounts.where((a) => a.accountType == 'bank').toList();
  }
}

/// Account to pre-select when [method] is chosen: the first match, except
/// for bank-type methods with several bank accounts, and none for credit.
int? defaultSpendAccount(List<AccountModel> accounts, String method) {
  if (method == SpendPaymentMethod.credit) return null;
  final matches = accountsForSpendMethod(accounts, method);
  if (matches.isEmpty) return null;
  const pickFirst = {
    SpendPaymentMethod.cash,
    SpendPaymentMethod.upi,
    SpendPaymentMethod.card,
  };
  if (!pickFirst.contains(method) && matches.length > 1) return null;
  return matches.first.id;
}

/// Methods to offer: UPI and Card only when an account is set up for them.
List<String> spendPaymentMethods(
  List<AccountModel> accounts, {
  required List<String> extra,
}) {
  return [
    SpendPaymentMethod.cash,
    if (accounts.any((a) => a.isUpiAccount)) SpendPaymentMethod.upi,
    if (accounts.any((a) => a.isCardAccount)) SpendPaymentMethod.card,
    ...extra,
  ];
}

String accountOptionLabel(AccountModel account) =>
    '${account.accountName} (${Formatters.currency(account.currentBalance)})';

// ---------------------------------------------------------------------------
// Status badge
// ---------------------------------------------------------------------------

class SpendStatusBadge extends StatelessWidget {
  final String status;

  const SpendStatusBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'paid' => ('Paid', AppColors.success),
      'partial' => ('Partial', AppColors.amber),
      _ => ('Pending', AppColors.error),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Small rounded label (category, purpose, counts, Active/Inactive).
class SpendChip extends StatelessWidget {
  final String label;
  final Color color;

  const SpendChip(this.label, {super.key, this.color = AppColors.textSecondary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w500,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Stats cards
// ---------------------------------------------------------------------------

/// The three cards above the list: today, this month, pending payments.
class SpendStatsRow extends StatelessWidget {
  final SpendStats stats;

  /// "Purchases" or "Expenses", for the "Today's ..." label.
  final String noun;

  const SpendStatsRow({super.key, required this.stats, required this.noun});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              label: "Today's $noun",
              count: stats.todayCount,
              amount: stats.todayTotal,
              color: AppColors.textPrimary,
              amountColor: AppColors.primaryDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              label: 'This Month',
              count: stats.monthCount,
              amount: stats.monthTotal,
              color: AppColors.textPrimary,
              amountColor: AppColors.primaryDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              label: 'Pending Payments',
              count: stats.pendingCount,
              amount: stats.pendingAmount,
              color: AppColors.error,
              amountColor: AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int count;
  final double amount;
  final Color color;
  final Color amountColor;

  const _StatCard({
    required this.label,
    required this.count,
    required this.amount,
    required this.color,
    required this.amountColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(
          children: [
            Text(
              label,
              style: AppTextStyles.caption,
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
            const SizedBox(height: 4),
            Text(
              '$count',
              style: AppTextStyles.headline3.copyWith(color: color),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                Formatters.currency(amount),
                style: AppTextStyles.body2.copyWith(
                  color: amountColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Search bar with a Filters button
// ---------------------------------------------------------------------------

class SpendSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  /// Number of active filters, shown on the Filters button; null hides it.
  final int? activeFilters;
  final VoidCallback? onFilters;

  const SpendSearchBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.activeFilters,
    this.onFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => TextField(
                controller: controller,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: hint,
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            controller.clear();
                            onChanged('');
                          },
                        ),
                ),
                onChanged: onChanged,
              ),
            ),
          ),
          if (onFilters != null) ...[
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: (activeFilters ?? 0) > 0,
              label: Text('${activeFilters ?? 0}'),
              child: OutlinedButton.icon(
                onPressed: onFilters,
                icon: const Icon(Icons.filter_list),
                label: const Text('Filters'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A read-only date field that opens a date picker; clearable.
class SpendDateField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final bool clearable;
  final bool enabled;
  final DateTime? firstDate;
  final DateTime? lastDate;

  const SpendDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.clearable = true,
    this.enabled = true,
    this.firstDate,
    this.lastDate,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: !enabled
          ? null
          : () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: value ?? now,
                firstDate: firstDate ?? DateTime(now.year - 10),
                lastDate: lastDate ?? DateTime(now.year + 5),
              );
              if (picked != null) onChanged(picked);
            },
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(
          labelText: label,
          enabled: enabled,
          prefixIcon: const Icon(Icons.event_outlined),
          suffixIcon: clearable && value != null && enabled
              ? IconButton(
                  tooltip: 'Clear date',
                  icon: const Icon(Icons.clear),
                  onPressed: () => onChanged(null),
                )
              : null,
        ),
        child: Text(value == null ? '' : formatSpendDate(value!)),
      ),
    );
  }
}

/// Dropdown of [NamedLookup] items with an "All ..." choice (filters) or
/// a required choice (forms).
class LookupDropdown extends StatelessWidget {
  final String label;
  final List<NamedLookup> items;
  final int? value;
  final ValueChanged<int?>? onChanged;

  /// Shown as the null option, e.g. "All Vendors"; null makes it required.
  final String? allLabel;
  final String? errorText;
  final IconData? icon;

  const LookupDropdown({
    super.key,
    required this.label,
    required this.items,
    required this.value,
    required this.onChanged,
    this.allLabel,
    this.errorText,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    // Keep the choice valid while the list (re)loads.
    final current = items.any((i) => i.id == value) ? value : null;
    return DropdownButtonFormField<int?>(
      // Recreate the field when the choice is set from outside (quick
      // add, clearing filters) or the options change.
      key: ValueKey('$label-$current-${items.length}'),
      value: current,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        prefixIcon: icon == null ? null : Icon(icon, size: 20),
      ),
      items: [
        if (allLabel != null)
          DropdownMenuItem<int?>(value: null, child: Text(allLabel!)),
        ...items.map(
          (i) => DropdownMenuItem<int?>(
            value: i.id,
            child: Text(i.name, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: onChanged,
      validator: allLabel == null
          ? (v) => v == null ? 'Please select ${label.replaceAll(' *', '').toLowerCase()}' : null
          : null,
    );
  }
}

/// Payment status filter: All / Pending / Partial / Paid.
class PaymentStatusDropdown extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;

  const PaymentStatusDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String?>(
      value: value,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Status'),
      items: const [
        DropdownMenuItem(value: null, child: Text('All Status')),
        DropdownMenuItem(value: 'pending', child: Text('Pending')),
        DropdownMenuItem(value: 'partial', child: Text('Partial')),
        DropdownMenuItem(value: 'paid', child: Text('Paid')),
      ],
      onChanged: onChanged,
    );
  }
}

/// Bottom sheet frame for the filter panel: title, fields, Clear/Apply.
Future<void> showSpendFilterSheet({
  required BuildContext context,
  required Widget Function(BuildContext, StateSetter) builder,
  required VoidCallback onClear,
  required VoidCallback onApply,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Filters', style: AppTextStyles.headline3),
              const SizedBox(height: 16),
              builder(context, setSheetState),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        onClear();
                        Navigator.pop(sheetContext);
                      },
                      child: const Text('Clear'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        onApply();
                        Navigator.pop(sheetContext);
                      },
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Record payment dialog
// ---------------------------------------------------------------------------

/// The web "Record Payment" modal. [onSubmit] returns an error message,
/// or null when the payment was recorded (the dialog then closes with true).
Future<bool?> showRecordPaymentDialog({
  required BuildContext context,
  required String number,
  required String description,
  required double due,
  required List<AccountModel> accounts,
  required List<String> methods,
  required Future<String?> Function(SpendPaymentRequest request) onSubmit,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => _RecordPaymentDialog(
      number: number,
      description: description,
      due: due,
      accounts: accounts,
      methods: methods,
      onSubmit: onSubmit,
    ),
  );
}

class _RecordPaymentDialog extends StatefulWidget {
  final String number;
  final String description;
  final double due;
  final List<AccountModel> accounts;
  final List<String> methods;
  final Future<String?> Function(SpendPaymentRequest request) onSubmit;

  const _RecordPaymentDialog({
    required this.number,
    required this.description,
    required this.due,
    required this.accounts,
    required this.methods,
    required this.onSubmit,
  });

  @override
  State<_RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<_RecordPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  String _method = SpendPaymentMethod.cash;
  int? _accountId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(text: plainAmount(widget.due));
    _accountId = defaultSpendAccount(widget.accounts, _method);
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSubmit(
      SpendPaymentRequest(
        amount: double.parse(_amount.text.trim()),
        paymentMethod: _method,
        accountId: _accountId!,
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
    final accounts = accountsForSpendMethod(widget.accounts, _method);
    return AlertDialog(
      title: const Text('Record Payment'),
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
                      Text(widget.number, style: AppTextStyles.body2),
                      Text(
                        widget.description,
                        style: AppTextStyles.body2,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Due: ${Formatters.currency(widget.due)}',
                        style: AppTextStyles.subtitle1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _amount,
                  enabled: !_saving,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: amountInputFormatters,
                  decoration: const InputDecoration(
                    labelText: 'Amount *',
                    prefixIcon: Icon(Icons.currency_rupee),
                  ),
                  validator: (v) {
                    final amount = double.tryParse(v?.trim() ?? '');
                    if (amount == null || amount <= 0) {
                      return 'Enter an amount above zero';
                    }
                    if (amount > widget.due + 0.001) {
                      return 'Cannot be more than the due amount';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _method,
                  decoration: const InputDecoration(labelText: 'Payment Method'),
                  items: widget.methods
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(SpendPaymentMethod.label(m)),
                        ),
                      )
                      .toList(),
                  onChanged: _saving
                      ? null
                      : (m) => setState(() {
                            _method = m ?? SpendPaymentMethod.cash;
                            _accountId =
                                defaultSpendAccount(widget.accounts, _method);
                          }),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  // Rebuild when the method changes the choices.
                  key: ValueKey(_method),
                  value: accounts.any((a) => a.id == _accountId)
                      ? _accountId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Debit From Account *',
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
                  onChanged:
                      _saving ? null : (id) => setState(() => _accountId = id),
                  validator: (id) => id == null ? 'Select an account' : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: AppColors.error)),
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
              : const Text('Record Payment'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Quick add and success dialogs
// ---------------------------------------------------------------------------

/// The web "+ Add New" modal: asks for a name (and optionally a
/// description), calls [onAdd] and closes when it returns no error.
Future<void> showQuickAddDialog({
  required BuildContext context,
  required String title,
  required String nameLabel,
  String? nameHint,
  bool withDescription = false,
  required Future<String?> Function(String name, String? description) onAdd,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _QuickAddDialog(
      title: title,
      nameLabel: nameLabel,
      nameHint: nameHint,
      withDescription: withDescription,
      onAdd: onAdd,
    ),
  );
}

class _QuickAddDialog extends StatefulWidget {
  final String title;
  final String nameLabel;
  final String? nameHint;
  final bool withDescription;
  final Future<String?> Function(String name, String? description) onAdd;

  const _QuickAddDialog({
    required this.title,
    required this.nameLabel,
    required this.nameHint,
    required this.withDescription,
    required this.onAdd,
  });

  @override
  State<_QuickAddDialog> createState() => _QuickAddDialogState();
}

class _QuickAddDialogState extends State<_QuickAddDialog> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a name');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final description = _description.text.trim();
    final error =
        await widget.onAdd(name, description.isEmpty ? null : description);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              enabled: !_saving,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: widget.nameLabel,
                hintText: widget.nameHint,
                errorText: _error,
              ),
              onSubmitted: (_) => _add(),
            ),
            if (widget.withDescription) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _description,
                enabled: !_saving,
                decoration: const InputDecoration(
                  labelText: 'Description (Optional)',
                  hintText: 'Brief description',
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _add,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Add'),
        ),
      ],
    );
  }
}

/// "Purchase Recorded Successfully!" with Add Another / View All.
/// Returns true for Add Another.
Future<bool?> showRecordedDialog({
  required BuildContext context,
  required String title,
  required String number,
  Widget? details,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: AppColors.success,
              size: 40,
            ),
          ),
          const SizedBox(height: 16),
          Text(title, style: AppTextStyles.subtitle1, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(number, style: AppTextStyles.body2),
          if (details != null) ...[const SizedBox(height: 16), details],
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Add Another'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('View All'),
        ),
      ],
    ),
  );
}

/// Section heading inside the forms ("Purchase Details", "Payment", ...).
class SpendSectionTitle extends StatelessWidget {
  final String text;

  const SpendSectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: AppTextStyles.subtitle1.copyWith(color: AppColors.primaryDark),
      ),
    );
  }
}

/// Coloured read-only box for "Total Amount" and "Balance".
class AmountBox extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;

  const AmountBox({
    super.key,
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: color.withOpacity(0.08),
      ),
      child: Text(
        Formatters.currency(amount),
        style: AppTextStyles.subtitle1.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
