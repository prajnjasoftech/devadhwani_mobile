import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/purchase_model.dart';
import '../../../data/models/spend_shared.dart';
import '../../../domain/repositories/purchase_repository.dart';
import '../../../injection_container.dart';
import '../../bloc/common/entity_form_cubit.dart';
import '../../bloc/common/spend_form_cubit.dart';
import '../../bloc/purchase/purchase_cubits.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/spend/spend_widgets.dart';

typedef _Cubit = SpendFormCubit<PurchaseModel>;
typedef _State = SpendFormState<PurchaseModel>;

/// New / Edit Purchase, matching the web PurchaseForm: vendor, category
/// and purpose (each with "+ Add New"), item, quantity and price, bill
/// number, then the payment made now.
class PurchaseFormPage extends StatefulWidget {
  const PurchaseFormPage({super.key});

  @override
  State<PurchaseFormPage> createState() => _PurchaseFormPageState();
}

class _PurchaseFormPageState extends State<PurchaseFormPage> {
  /// Bumped by "Add Another" to start a fresh, empty form.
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
            const SnackBar(content: Text('Purchase updated successfully')),
          );
          Navigator.of(context).pop(true);
          return;
        }
        final another = await showRecordedDialog(
          context: context,
          title: 'Purchase Recorded Successfully!',
          number: state.entity?.purchaseNumber ?? '',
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
            title: Text(cubit.isEdit ? 'Edit Purchase' : 'New Purchase'),
          ),
          body: switch (_section(state.status)) {
            _Section.loading => const Center(child: CircularProgressIndicator()),
            _Section.error => ErrorState(
                message: state.error ?? 'Failed to fetch purchase',
                onRetry: cubit.load,
              ),
            _Section.form => _PurchaseForm(
                key: ValueKey(_generation),
                purchase: cubit.isEdit ? state.entity : null,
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

const _units = <String, String>{
  'kg': 'Kilogram (kg)',
  'g': 'Gram (g)',
  'litre': 'Litre',
  'ml': 'Millilitre (ml)',
  'nos': 'Numbers (nos)',
  'packet': 'Packet',
  'box': 'Box',
  'bundle': 'Bundle',
};

class _PurchaseForm extends StatefulWidget {
  final PurchaseModel? purchase;

  const _PurchaseForm({super.key, this.purchase});

  @override
  State<_PurchaseForm> createState() => _PurchaseFormState();
}

class _PurchaseFormState extends State<_PurchaseForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _item;
  late final TextEditingController _quantity;
  late final TextEditingController _unitPrice;
  late final TextEditingController _bill;
  late final TextEditingController _notes;
  late final TextEditingController _paid;

  late DateTime _date;
  int? _vendorId;
  int? _categoryId;
  int? _purposeId;
  String? _unit;
  String _method = SpendPaymentMethod.cash;
  int? _accountId;

  bool get _isEdit => widget.purchase != null;

  @override
  void initState() {
    super.initState();
    final p = widget.purchase;
    _item = TextEditingController(text: p?.itemDescription ?? '');
    _quantity =
        TextEditingController(text: p == null ? '1' : plainAmount(p.quantity));
    _unitPrice =
        TextEditingController(text: p == null ? '' : plainAmount(p.unitPrice));
    _bill = TextEditingController(text: p?.billNumber ?? '');
    _notes = TextEditingController(text: p?.notes ?? '');
    _paid = TextEditingController(text: '0');
    _date = p?.purchaseDate ?? DateTime.now();
    _vendorId = p?.vendorId;
    _categoryId = p?.categoryId;
    _purposeId = p?.purposeId;
    _unit = _units.containsKey(p?.unit) ? p!.unit : null;

    final accounts = context.read<_Cubit>().state.accounts;
    _accountId = defaultSpendAccount(accounts, _method);

    for (final c in [_quantity, _unitPrice, _paid]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_item, _quantity, _unitPrice, _bill, _notes, _paid]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _total =>
      (double.tryParse(_quantity.text) ?? 0) *
      (double.tryParse(_unitPrice.text) ?? 0);

  double get _paidNow => double.tryParse(_paid.text) ?? 0;

  /// The account field shows only when something is paid now, by a
  /// method other than credit (as on the web form).
  bool get _needsAccount =>
      _paidNow > 0 && _method != SpendPaymentMethod.credit;

  String? _text(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final cubit = context.read<_Cubit>();
    final repository = sl<PurchaseRepository>();
    final total = _total;
    final existing = widget.purchase;
    final paid = existing?.paidAmount ?? _paidNow;
    final request = PurchaseRequest(
      purchaseDate: _date,
      vendorId: _vendorId!,
      categoryId: _categoryId!,
      purposeId: _purposeId!,
      itemDescription: _item.text.trim(),
      quantity: double.parse(_quantity.text.trim()),
      unit: _unit,
      unitPrice: double.parse(_unitPrice.text.trim()),
      billNumber: _text(_bill),
      notes: _text(_notes),
      paymentStatus: paymentStatusFor(paid, total),
      paidAmount: _isEdit ? null : _paidNow,
      paymentMethod: _isEdit ? null : _method,
      accountId: _isEdit || !_needsAccount ? null : _accountId,
    );
    cubit.save(
      () => existing == null
          ? repository.createPurchase(request)
          : repository.updatePurchase(existing.id, request),
    );
  }

  Future<void> _quickAdd(String key, String title, String label, String hint) {
    final cubit = context.read<_Cubit>();
    return showQuickAddDialog(
      context: context,
      title: title,
      nameLabel: label,
      nameHint: hint,
      onAdd: (name, _) async {
        final result = await quickAddPurchaseLookup(
          cubit,
          sl<PurchaseRepository>(),
          key,
          name,
        );
        return result.fold((error) => error, (item) {
          setState(() {
            switch (key) {
              case PurchaseLookups.vendors:
                _vendorId = item.id;
              case PurchaseLookups.categories:
                _categoryId = item.id;
              default:
                _purposeId = item.id;
            }
          });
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
              const SpendSectionTitle('Purchase Details'),
              SpendDateField(
                label: 'Purchase Date *',
                value: _date,
                clearable: false,
                enabled: !saving,
                lastDate: DateTime.now(),
                onChanged: (d) => setState(() => _date = d ?? _date),
              ),
              const SizedBox(height: 16),
              _withAddNew(
                LookupDropdown(
                  label: 'Vendor *',
                  icon: Icons.storefront_outlined,
                  items: state.lookup(PurchaseLookups.vendors),
                  value: _vendorId,
                  errorText: errors['vendor_id'],
                  onChanged:
                      saving ? null : (id) => setState(() => _vendorId = id),
                ),
                onAdd: saving
                    ? null
                    : () => _quickAdd(
                          PurchaseLookups.vendors,
                          'Add New Vendor',
                          'Vendor Name',
                          'Enter vendor name',
                        ),
              ),
              const SizedBox(height: 16),
              _withAddNew(
                LookupDropdown(
                  label: 'Category *',
                  icon: Icons.category_outlined,
                  items: state.lookup(PurchaseLookups.categories),
                  value: _categoryId,
                  errorText: errors['category_id'],
                  onChanged:
                      saving ? null : (id) => setState(() => _categoryId = id),
                ),
                onAdd: saving
                    ? null
                    : () => _quickAdd(
                          PurchaseLookups.categories,
                          'Add New Category',
                          'Category Name',
                          'e.g., Flowers, Ghee, etc.',
                        ),
              ),
              const SizedBox(height: 16),
              _withAddNew(
                LookupDropdown(
                  label: 'Purpose *',
                  icon: Icons.flag_outlined,
                  items: state.lookup(PurchaseLookups.purposes),
                  value: _purposeId,
                  errorText: errors['purpose_id'],
                  onChanged:
                      saving ? null : (id) => setState(() => _purposeId = id),
                ),
                onAdd: saving
                    ? null
                    : () => _quickAdd(
                          PurchaseLookups.purposes,
                          'Add New Purpose',
                          'Purpose Name',
                          'e.g., Daily Use, Festival, etc.',
                        ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _item,
                enabled: !saving,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Item Description *',
                  hintText: 'e.g., Fresh flowers for daily pooja',
                  errorText: errors['item_description'],
                ),
                validator: (v) {
                  final text = v?.trim() ?? '';
                  if (text.isEmpty) return 'Please enter item description';
                  if (text.length > 500) return 'Must be 500 characters or fewer';
                  return null;
                },
              ),
              const SizedBox(height: 24),
              const SpendSectionTitle('Quantity & Price'),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantity,
                      enabled: !saving,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: amountInputFormatters,
                      decoration: InputDecoration(
                        labelText: 'Quantity *',
                        errorText: errors['quantity'],
                      ),
                      validator: (v) {
                        final q = double.tryParse(v?.trim() ?? '');
                        if (q == null || q < 0.01) return 'Enter quantity';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      value: _unit,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Unit'),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Select Unit'),
                        ),
                        ..._units.entries.map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(e.value, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                      onChanged:
                          saving ? null : (u) => setState(() => _unit = u),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _unitPrice,
                      enabled: !saving,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: amountInputFormatters,
                      decoration: InputDecoration(
                        labelText: 'Unit Price *',
                        prefixText: '₹ ',
                        errorText: errors['unit_price'],
                      ),
                      validator: (v) => double.tryParse(v?.trim() ?? '') == null
                          ? 'Enter unit price'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AmountBox(
                      label: 'Total Amount',
                      amount: _total,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _bill,
                enabled: !saving,
                decoration: InputDecoration(
                  labelText: 'Bill/Invoice Number',
                  hintText: 'Optional',
                  errorText: errors['bill_number'],
                ),
              ),
              const SizedBox(height: 24),
              const SpendSectionTitle('Payment'),
              if (_isEdit)
                _PaymentSummary(
                  paid: widget.purchase!.paidAmount,
                  total: _total,
                  account: widget.purchase!.accountName,
                )
              else
                ..._buildPaymentFields(state, saving),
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
                      : Text(_isEdit ? 'Update Purchase' : 'Save Purchase'),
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
      extra: const [SpendPaymentMethod.bankTransfer, SpendPaymentMethod.credit],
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
                      child: Text(
                        SpendPaymentMethod.label(m),
                        overflow: TextOverflow.ellipsis,
                      ),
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
      if (_needsAccount) ...[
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

  Widget _withAddNew(Widget field, {required VoidCallback? onAdd}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        field,
        TextButton(
          onPressed: onAdd,
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: const Text('+ Add New'),
        ),
      ],
    );
  }
}

/// Payment as recorded, shown read-only when editing. More payments are
/// added from the list ("Add Payment"), which also writes the ledger.
class _PaymentSummary extends StatelessWidget {
  final double paid;
  final double total;
  final String? account;

  const _PaymentSummary({
    required this.paid,
    required this.total,
    this.account,
  });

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
