import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../data/models/employee_model.dart';
import '../../../data/models/spend_shared.dart';
import '../../../domain/repositories/employee_repository.dart';
import '../../../injection_container.dart';
import '../../bloc/common/entity_form_cubit.dart';
import '../../bloc/common/spend_form_cubit.dart';
import '../../bloc/employee/employee_cubits.dart';
import '../../widgets/common/record_form_scaffold.dart';
import '../../widgets/employee/employee_widgets.dart';
import '../../widgets/spend/spend_widgets.dart';

typedef _Cubit = SpendFormCubit<EmployeePaymentModel>;

/// Add / Edit Payment, matching the web EmployeePaymentForm. On edit the
/// employee, method and account are read-only, because the API keeps them.
class EmployeePaymentFormPage extends StatelessWidget {
  const EmployeePaymentFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<_Cubit>();
    return RecordFormScaffold<EmployeePaymentModel>(
      title: cubit.isEdit ? 'Edit Payment' : 'Add Payment',
      onSaved: (context, _) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              cubit.isEdit
                  ? 'Payment updated successfully'
                  : 'Payment recorded successfully',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      },
      formBuilder: (_) => _PaymentForm(
        payment: cubit.isEdit ? cubit.state.entity : null,
      ),
    );
  }
}

class _PaymentForm extends StatefulWidget {
  final EmployeePaymentModel? payment;

  const _PaymentForm({this.payment});

  @override
  State<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<_PaymentForm> {
  final _formKey = GlobalKey<FormState>();
  late final _description =
      TextEditingController(text: widget.payment?.description);
  late final _amount = TextEditingController(
    text: widget.payment == null ? null : plainAmount(widget.payment!.amount),
  );
  late final _reference =
      TextEditingController(text: widget.payment?.referenceNumber);
  late final _notes = TextEditingController(text: widget.payment?.notes);

  late DateTime _date = widget.payment?.paymentDate ?? DateTime.now();
  late String _type = widget.payment?.paymentType ?? 'bonus';
  int? _employeeId;
  String _method = SpendPaymentMethod.cash;
  late int? _accountId =
      defaultSpendAccount(context.read<_Cubit>().state.accounts, _method);

  @override
  void dispose() {
    for (final c in [_description, _amount, _reference, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  static String? _text(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final id = widget.payment?.id;
    final request = EmployeePaymentRequest(
      employeeId: id == null ? _employeeId : null,
      paymentDate: _date,
      paymentType: _type,
      description: _description.text.trim(),
      amount: double.parse(_amount.text.trim()),
      paymentMethod: id == null ? _method : null,
      accountId: id == null ? _accountId : null,
      referenceNumber: _text(_reference),
      notes: _text(_notes),
    );
    final repository = sl<EmployeeRepository>();
    context.read<_Cubit>().save(
          () => id == null
              ? repository.createPayment(request)
              : repository.updatePayment(id, request),
        );
  }

  Widget _readOnly(String label, String value) => InputDecorator(
        decoration: InputDecoration(labelText: label, enabled: false),
        child: Text(value, style: AppTextStyles.body2),
      );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<_Cubit>().state;
    final saving = state.status == EntityFormStatus.saving;
    final errors = state.fieldErrors;
    final payment = widget.payment;
    const gap = SizedBox(height: 16);

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SpendSectionTitle('Payment Details'),
            if (payment != null)
              _readOnly(
                'Employee',
                '${payment.employeeCode} - ${payment.employeeName}',
              )
            else
              LookupDropdown(
                label: 'Employee *',
                icon: Icons.person_outline,
                items: state.lookup(EmployeeLookups.employees),
                value: _employeeId,
                errorText: errors['employee_id'],
                onChanged:
                    saving ? null : (id) => setState(() => _employeeId = id),
              ),
            gap,
            SpendDateField(
              label: 'Payment Date *',
              value: _date,
              clearable: false,
              enabled: !saving,
              firstDate: DateTime(2000),
              onChanged: (d) => setState(() => _date = d ?? _date),
            ),
            gap,
            DropdownButtonFormField<String>(
              value: employeePaymentTypes.containsKey(_type) ? _type : 'other',
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Payment Type *',
                errorText: errors['payment_type'],
              ),
              items: [
                for (final entry in employeePaymentTypes.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: saving ? null : (v) => setState(() => _type = v!),
            ),
            gap,
            TextFormField(
              controller: _description,
              enabled: !saving,
              maxLength: 255,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Description *',
                hintText: 'e.g., Festival bonus, Travel reimbursement',
                counterText: '',
                errorText: errors['description'],
              ),
              validator: (v) => (v?.trim() ?? '').isEmpty
                  ? 'Description is required'
                  : null,
            ),
            gap,
            TextFormField(
              controller: _amount,
              enabled: !saving,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: amountInputFormatters,
              decoration: InputDecoration(
                labelText: 'Amount *',
                prefixIcon: const Icon(Icons.currency_rupee),
                helperText: payment == null
                    ? null
                    : 'Changing this does not adjust the account balance '
                        'or ledger',
                helperMaxLines: 2,
                errorText: errors['amount'],
              ),
              validator: (v) => (double.tryParse(v?.trim() ?? '') ?? 0) <= 0
                  ? 'Enter an amount above zero'
                  : null,
            ),
            const SizedBox(height: 24),
            const SpendSectionTitle('Payment Method'),
            if (payment != null) ...[
              _readOnly(
                'Paid by',
                [
                  SpendPaymentMethod.label(payment.paymentMethod),
                  if (payment.accountName != null) 'via ${payment.accountName}',
                ].join(' '),
              ),
              gap,
              TextFormField(
                controller: _reference,
                enabled: !saving,
                maxLength: 100,
                decoration: InputDecoration(
                  labelText: 'Reference Number',
                  hintText: 'Transaction ID / Cheque No.',
                  counterText: '',
                  errorText: errors['reference_number'],
                ),
              ),
            ] else
              PaymentSourceFields(
                accounts: state.accounts,
                method: _method,
                accountId: _accountId,
                reference: _reference,
                enabled: !saving,
                errors: errors,
                onChanged: (method, accountId) => setState(() {
                  _method = method;
                  _accountId = accountId;
                }),
              ),
            const SizedBox(height: 24),
            const SpendSectionTitle('Additional Notes'),
            TextFormField(
              controller: _notes,
              enabled: !saving,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Notes',
                hintText: 'Any additional notes...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            SubmitButton(
              label: payment == null ? 'Record Payment' : 'Update Payment',
              saving: saving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
