import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../config/theme/app_theme.dart';
import '../../../data/models/lookup_models.dart';
import '../../../data/models/pooja_detail_model.dart';
import '../../bloc/lookup/lookup_bloc.dart';
import '../../bloc/pooja/pooja_form_cubit.dart';
import '../../widgets/common/error_state.dart';

/// Add or edit a pooja, matching the web PoojaForm: name, deity and
/// description, then frequency, next pooja date, amount and the
/// "devotee required" and "active" options.
class PoojaFormPage extends StatelessWidget {
  const PoojaFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PoojaFormCubit>();

    return BlocConsumer<PoojaFormCubit, PoojaFormState>(
      listenWhen: (previous, current) =>
          current.status == PoojaFormStatus.saved ||
          // A failed save (validation errors also show under their fields).
          (current.error != null &&
              current.status == PoojaFormStatus.ready &&
              previous.status == PoojaFormStatus.saving),
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        if (state.status == PoojaFormStatus.saved) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                cubit.isEdit
                    ? 'Pooja updated successfully'
                    : 'Pooja created successfully',
              ),
            ),
          );
          Navigator.of(context).pop(true);
        } else {
          messenger.showSnackBar(
            SnackBar(
              content: Text(state.error!),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      buildWhen: (previous, current) =>
          // Rebuild the scaffold only when switching between loading,
          // load error and the form; the form handles its own updates.
          _section(previous.status) != _section(current.status),
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: Text(cubit.isEdit ? 'Edit Pooja' : 'Add Pooja'),
          ),
          body: switch (_section(state.status)) {
            _Section.loading =>
              const Center(child: CircularProgressIndicator()),
            _Section.error => ErrorState(
                message: state.error ?? 'Failed to fetch pooja',
                onRetry: cubit.load,
              ),
            _Section.form => _PoojaForm(pooja: state.pooja),
          },
        );
      },
    );
  }

  static _Section _section(PoojaFormStatus status) => switch (status) {
        PoojaFormStatus.loading => _Section.loading,
        PoojaFormStatus.loadFailed => _Section.error,
        _ => _Section.form,
      };
}

enum _Section { loading, error, form }

class _PoojaForm extends StatefulWidget {
  final PoojaDetailModel? pooja;

  const _PoojaForm({this.pooja});

  @override
  State<_PoojaForm> createState() => _PoojaFormState();
}

class _PoojaFormState extends State<_PoojaForm> {
  static final _displayDate = DateFormat('dd MMM yyyy');
  static final _apiDate = DateFormat('yyyy-MM-dd');

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _amountController;
  late final TextEditingController _dateController;
  int? _deityId;
  late PoojaFrequency _frequency;
  DateTime? _nextPoojaDate;
  late bool _devoteeRequired;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    final pooja = widget.pooja;
    _nameController = TextEditingController(text: pooja?.name ?? '');
    _descriptionController =
        TextEditingController(text: pooja?.description ?? '');
    _amountController = TextEditingController(
      text: pooja == null ? '0' : _formatAmount(pooja.amount),
    );
    _deityId = pooja?.deityId;
    // New poojas default to "One Time", as on the web form.
    _frequency = pooja?.frequency ?? PoojaFrequency.once;
    _nextPoojaDate = pooja?.nextPoojaDateTime;
    _dateController = TextEditingController(
      text: _nextPoojaDate == null ? '' : _displayDate.format(_nextPoojaDate!),
    );
    _devoteeRequired = pooja?.devoteeRequired ?? false;
    _isActive = pooja?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  /// 150.0 -> "150", 150.5 -> "150.50".
  static String _formatAmount(double amount) => amount == amount.truncate()
      ? amount.toStringAsFixed(0)
      : amount.toStringAsFixed(2);

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextPoojaDate ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _nextPoojaDate = picked;
      _dateController.text = _displayDate.format(picked);
    });
  }

  void _clearDate() {
    setState(() {
      _nextPoojaDate = null;
      _dateController.clear();
    });
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final description = _descriptionController.text.trim();
    context.read<PoojaFormCubit>().save(
          PoojaRequest(
            name: _nameController.text.trim(),
            deityId: _deityId,
            description: description.isEmpty ? null : description,
            frequency: _frequency,
            nextPoojaDate: _nextPoojaDate == null
                ? null
                : _apiDate.format(_nextPoojaDate!),
            amount: double.tryParse(_amountController.text.trim()) ?? 0,
            devoteeRequired: _devoteeRequired,
            isActive: _isActive,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PoojaFormCubit, PoojaFormState>(
      builder: (context, state) {
        final saving = state.status == PoojaFormStatus.saving;
        final errors = state.fieldErrors;

        return Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const _SectionTitle('Pooja Details'),
              TextFormField(
                controller: _nameController,
                enabled: !saving,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Pooja Name *',
                  prefixIcon: const Icon(Icons.temple_hindu_outlined),
                  errorText: errors['name'],
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return 'Pooja name is required';
                  if (v.length > 255) return 'Must be 255 characters or fewer';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _buildDeityField(errors['deity_id'], enabled: !saving),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                enabled: !saving,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Description',
                  hintText: 'Brief description of the pooja...',
                  alignLabelWithHint: true,
                  errorText: errors['description'],
                ),
              ),
              const SizedBox(height: 24),
              const _SectionTitle('Schedule & Pricing'),
              DropdownButtonFormField<PoojaFrequency>(
                value: _frequency,
                decoration: InputDecoration(
                  labelText: 'Frequency *',
                  prefixIcon: const Icon(Icons.repeat),
                  errorText: errors['frequency'],
                ),
                items: PoojaFrequency.values
                    .map(
                      (f) => DropdownMenuItem(value: f, child: Text(f.label)),
                    )
                    .toList(),
                onChanged: saving
                    ? null
                    : (value) {
                        if (value != null) setState(() => _frequency = value);
                      },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dateController,
                enabled: !saving,
                readOnly: true,
                onTap: _pickDate,
                decoration: InputDecoration(
                  labelText: 'Next Pooja Date',
                  hintText: 'Not set',
                  prefixIcon: const Icon(Icons.event_outlined),
                  errorText: errors['next_pooja_date'],
                  suffixIcon: _nextPoojaDate == null
                      ? null
                      : IconButton(
                          tooltip: 'Clear date',
                          icon: const Icon(Icons.clear),
                          onPressed: saving ? null : _clearDate,
                        ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                enabled: !saving,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText: 'Amount (₹) *',
                  prefixIcon: const Icon(Icons.currency_rupee),
                  errorText: errors['amount'],
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return 'Amount is required';
                  final amount = double.tryParse(v);
                  if (amount == null) return 'Enter a valid amount';
                  if (amount < 0) return 'Amount cannot be negative';
                  return null;
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Devotee Required'),
                subtitle: Text(
                  errors['devotee_required'] ??
                      'Bookings must name at least one devotee',
                  style: errors['devotee_required'] != null
                      ? const TextStyle(color: AppColors.error)
                      : null,
                ),
                value: _devoteeRequired,
                onChanged: saving
                    ? null
                    : (value) => setState(() => _devoteeRequired = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                subtitle: Text(
                  errors['is_active'] ?? 'Inactive poojas cannot be booked',
                  style: errors['is_active'] != null
                      ? const TextStyle(color: AppColors.error)
                      : null,
                ),
                value: _isActive,
                onChanged: saving
                    ? null
                    : (value) => setState(() => _isActive = value),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: saving ? null : _submit,
                  child: saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          widget.pooja == null
                              ? 'Create Pooja'
                              : 'Update Pooja',
                        ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: saving ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDeityField(String? error, {required bool enabled}) {
    return BlocBuilder<LookupBloc, LookupState>(
      builder: (context, lookup) {
        final deities = <DeityModel>[
          if (lookup is LookupLoaded) ...lookup.deities,
        ];
        // The lookup list may not include the pooja's current deity (for
        // example an inactive one); keep it selectable so editing doesn't
        // silently drop it.
        final current = widget.pooja;
        if (_deityId != null &&
            !deities.any((d) => d.id == _deityId) &&
            current?.deityId == _deityId) {
          deities.add(
            DeityModel(
              id: _deityId!,
              name: current?.deityName ?? 'Deity #$_deityId',
            ),
          );
        }
        final value = deities.any((d) => d.id == _deityId) ? _deityId : null;

        return DropdownButtonFormField<int?>(
          value: value,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Deity',
            prefixIcon: const Icon(Icons.auto_awesome_outlined),
            errorText: error,
            helperText: lookup is LookupLoading ? 'Loading deities...' : null,
          ),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('No specific deity'),
            ),
            ...deities.map(
              (d) => DropdownMenuItem<int?>(
                value: d.id,
                child: Text(d.name, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: enabled ? (id) => setState(() => _deityId = id) : null,
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: AppTextStyles.subtitle1.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}
