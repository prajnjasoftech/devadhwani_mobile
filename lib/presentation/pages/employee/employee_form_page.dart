import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../data/models/employee_model.dart';
import '../../../domain/repositories/employee_repository.dart';
import '../../../injection_container.dart';
import '../../bloc/common/entity_form_cubit.dart';
import '../../bloc/common/spend_form_cubit.dart';
import '../../bloc/employee/employee_cubits.dart';
import '../../widgets/common/record_form_scaffold.dart';
import '../../widgets/employee/employee_widgets.dart';
import '../../widgets/spend/spend_widgets.dart';

typedef _Cubit = SpendFormCubit<EmployeeModel>;

/// Password the API gives a login created with an employee; it must be
/// changed at the first login.
const _defaultPassword = 'Employee@123';

/// Add / Edit Employee, matching the web EmployeeForm.
class EmployeeFormPage extends StatefulWidget {
  const EmployeeFormPage({super.key});

  @override
  State<EmployeeFormPage> createState() => _EmployeeFormPageState();
}

class _EmployeeFormPageState extends State<EmployeeFormPage> {
  /// Bumped by "Add Another" to start a fresh, empty form.
  int _generation = 0;

  Future<void> _onSaved(BuildContext context, EmployeeModel? saved) async {
    final cubit = context.read<_Cubit>();
    if (cubit.isEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Employee updated successfully')),
      );
      Navigator.of(context).pop(true);
      return;
    }
    final another = await showRecordedDialog(
      context: context,
      title: 'Employee Added Successfully!',
      number: '${saved?.employeeCode ?? ''} - ${saved?.name ?? ''}',
      details: saved == null || !saved.isAppUser
          ? null
          : _LoginDetails(contactNumber: saved.contactNumber),
    );
    if (!context.mounted) return;
    if (another == true) {
      setState(() => _generation++);
      cubit.startAnother();
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<_Cubit>();
    return RecordFormScaffold<EmployeeModel>(
      title: cubit.isEdit ? 'Edit Employee' : 'Add Employee',
      onSaved: _onSaved,
      formBuilder: (context) => _EmployeeForm(
        key: ValueKey(_generation),
        employee: cubit.isEdit ? cubit.state.entity : null,
      ),
    );
  }
}

class _LoginDetails extends StatelessWidget {
  final String contactNumber;

  const _LoginDetails({required this.contactNumber});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.warning.withOpacity(0.4)),
      ),
      child: SelectableText(
        'App User Created\n'
        'Login: $contactNumber\n'
        'Password: $_defaultPassword',
        style: AppTextStyles.body2.copyWith(color: AppColors.textPrimary),
      ),
    );
  }
}

class _EmployeeForm extends StatefulWidget {
  final EmployeeModel? employee;

  const _EmployeeForm({super.key, this.employee});

  @override
  State<_EmployeeForm> createState() => _EmployeeFormState();
}

class _EmployeeFormState extends State<_EmployeeForm> {
  static final _mobile = RegExp(r'^[6-9]\d{9}$');
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _controllers = <TextEditingController>[];

  late final _name = _controller(widget.employee?.name);
  late final _designation = _controller(widget.employee?.designation);
  late final _contact = _controller(widget.employee?.contactNumber);
  late final _alternate = _controller(widget.employee?.alternateContact);
  late final _email = _controller(widget.employee?.email);
  late final _address = _controller(widget.employee?.address);
  late final _salary = _controller(
    widget.employee == null ? null : plainAmount(widget.employee!.basicSalary),
  );
  late final _bankName = _controller(widget.employee?.bankName);
  late final _bankAccount = _controller(widget.employee?.bankAccountNumber);
  late final _ifsc = _controller(widget.employee?.ifscCode);
  late final _pan = _controller(widget.employee?.panNumber);
  late final _aadhaar = _controller(widget.employee?.aadhaarNumber);
  late final _notes = _controller(widget.employee?.notes);

  late DateTime _joining = widget.employee?.dateOfJoining ?? DateTime.now();
  late DateTime? _birth = widget.employee?.dateOfBirth;
  bool _createUser = false;
  int? _roleId;

  bool get _isEdit => widget.employee != null;

  TextEditingController _controller(String? text) {
    final controller = TextEditingController(text: text);
    _controllers.add(controller);
    return controller;
  }

  @override
  void dispose() {
    for (final c in _controllers) {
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
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please check the highlighted fields')),
      );
      return;
    }
    final request = EmployeeRequest(
      name: _name.text.trim(),
      designation: _designation.text.trim(),
      contactNumber: _contact.text.trim(),
      alternateContact: _text(_alternate),
      email: _text(_email),
      address: _text(_address),
      dateOfBirth: _birth,
      dateOfJoining: _joining,
      basicSalary: double.parse(_salary.text.trim()),
      bankName: _text(_bankName),
      bankAccountNumber: _text(_bankAccount),
      ifscCode: _text(_ifsc),
      panNumber: _text(_pan),
      aadhaarNumber: _text(_aadhaar),
      notes: _text(_notes),
      appUserRoleId: !_isEdit && _createUser ? _roleId : null,
    );
    final repository = sl<EmployeeRepository>();
    final id = widget.employee?.id;
    context.read<_Cubit>().save(
          () => id == null
              ? repository.createEmployee(request)
              : repository.updateEmployee(id, request),
        );
  }

  String? _checkMobile(String? value, {required bool required}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return required ? 'Contact number is required' : null;
    return _mobile.hasMatch(text)
        ? null
        : 'Enter a valid 10-digit Indian mobile number';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<_Cubit>().state;
    final saving = state.status == EntityFormStatus.saving;
    final errors = state.fieldErrors;

    Widget field(
      TextEditingController controller,
      String label,
      String apiField, {
      String? hint,
      IconData? icon,
      int lines = 1,
      int? maxLength,
      TextInputType? keyboard,
      TextCapitalization capitalization = TextCapitalization.none,
      List<TextInputFormatter>? formatters,
      FormFieldValidator<String>? validator,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          controller: controller,
          enabled: !saving,
          minLines: lines,
          maxLines: lines == 1 ? 1 : lines + 2,
          maxLength: maxLength,
          keyboardType: keyboard,
          textCapitalization: capitalization,
          inputFormatters: formatters,
          validator: validator,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            prefixIcon: icon == null ? null : Icon(icon),
            counterText: '',
            alignLabelWithHint: lines > 1,
            errorText: errors[apiField],
          ),
        ),
      );
    }

    FormFieldValidator<String> required(String message) =>
        (v) => (v?.trim() ?? '').isEmpty ? message : null;

    return Form(
      key: _formKey,
      // Not a lazy list: every field must exist to be validated.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SpendSectionTitle('Basic Information'),
            field(
              _name,
              'Full Name *',
              'name',
              icon: Icons.person_outline,
              maxLength: 255,
              capitalization: TextCapitalization.words,
              validator: required('Name is required'),
            ),
            field(
              _designation,
              'Designation *',
              'designation',
              hint: 'e.g., Priest, Peon, Manager',
              icon: Icons.badge_outlined,
              maxLength: 255,
              capitalization: TextCapitalization.words,
              validator: required('Designation is required'),
            ),
            SpendDateField(
              label: 'Date of Joining *',
              value: _joining,
              clearable: false,
              enabled: !saving,
              firstDate: DateTime(1920),
              onChanged: (d) => setState(() => _joining = d ?? _joining),
            ),
            const SizedBox(height: 16),
            field(
              _contact,
              'Contact Number *',
              'contact_number',
              hint: '10-digit mobile number',
              icon: Icons.phone_outlined,
              maxLength: 10,
              keyboard: TextInputType.phone,
              formatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (v) => _checkMobile(v, required: true),
            ),
            field(
              _alternate,
              'Alternate Contact',
              'alternate_contact',
              hint: '10-digit mobile number',
              icon: Icons.phone_outlined,
              maxLength: 10,
              keyboard: TextInputType.phone,
              formatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (v) => _checkMobile(v, required: false),
            ),
            field(
              _email,
              'Email',
              'email',
              hint: 'Optional',
              icon: Icons.email_outlined,
              maxLength: 255,
              keyboard: TextInputType.emailAddress,
              validator: (v) {
                final text = v?.trim() ?? '';
                return text.isEmpty || _emailPattern.hasMatch(text)
                    ? null
                    : 'Enter a valid email address';
              },
            ),
            SpendDateField(
              label: 'Date of Birth',
              value: _birth,
              enabled: !saving,
              firstDate: DateTime(1920),
              lastDate: DateTime.now(),
              onChanged: (d) => setState(() => _birth = d),
            ),
            const SizedBox(height: 16),
            field(_address, 'Address', 'address', lines: 2),
            const SizedBox(height: 8),
            const SpendSectionTitle('Salary & Bank Details'),
            field(
              _salary,
              'Basic Salary *',
              'basic_salary',
              icon: Icons.currency_rupee,
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              formatters: amountInputFormatters,
              validator: (v) => double.tryParse(v?.trim() ?? '') == null
                  ? 'Enter the basic salary'
                  : null,
            ),
            field(
              _bankName,
              'Bank Name',
              'bank_name',
              hint: 'e.g., State Bank of India',
              maxLength: 255,
              capitalization: TextCapitalization.words,
            ),
            field(
              _bankAccount,
              'Account Number',
              'bank_account_number',
              maxLength: 50,
            ),
            field(
              _ifsc,
              'IFSC Code',
              'ifsc_code',
              hint: 'e.g., SBIN0001234',
              maxLength: 20,
              capitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: 8),
            const SpendSectionTitle('ID Documents'),
            field(
              _pan,
              'PAN Number',
              'pan_number',
              hint: 'e.g., ABCDE1234F',
              maxLength: 20,
              capitalization: TextCapitalization.characters,
            ),
            field(
              _aadhaar,
              'Aadhaar Number',
              'aadhaar_number',
              hint: 'e.g., 1234 5678 9012',
              maxLength: 20,
            ),
            if (!_isEdit) ...[
              const SizedBox(height: 8),
              const SpendSectionTitle('Application Access'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Create as Application User'),
                subtitle: const Text(
                  'Employee can login with their contact number',
                ),
                value: _createUser,
                onChanged: saving
                    ? null
                    : (v) => setState(() {
                          _createUser = v;
                          if (!v) _roleId = null;
                        }),
              ),
              if (_createUser) ...[
                const SizedBox(height: 8),
                LookupDropdown(
                  label: 'Role *',
                  items: state.lookup(EmployeeLookups.roles),
                  value: _roleId,
                  errorText: errors['role_id'],
                  onChanged:
                      saving ? null : (id) => setState(() => _roleId = id),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Default password will be: $_defaultPassword',
                  style: AppTextStyles.caption,
                ),
              ],
              const SizedBox(height: 16),
            ],
            const SizedBox(height: 8),
            const SpendSectionTitle('Additional Notes'),
            field(_notes, 'Notes', 'notes', lines: 3),
            const SizedBox(height: 8),
            SubmitButton(
              label: _isEdit ? 'Update Employee' : 'Add Employee',
              saving: saving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
