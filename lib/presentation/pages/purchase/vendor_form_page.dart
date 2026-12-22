import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../data/models/purchase_model.dart';
import '../../../domain/repositories/purchase_repository.dart';
import '../../../injection_container.dart';
import '../../bloc/common/entity_form_cubit.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/spend/spend_widgets.dart';

typedef _Cubit = EntityFormCubit<VendorModel>;
typedef _State = EntityFormState<VendorModel>;

/// Add / Edit Vendor, matching the web VendorForm.
class VendorFormPage extends StatelessWidget {
  const VendorFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<_Cubit>();
    return BlocConsumer<_Cubit, _State>(
      listenWhen: (p, c) =>
          c.status == EntityFormStatus.saved ||
          (c.error != null &&
              c.status == EntityFormStatus.ready &&
              p.status == EntityFormStatus.saving),
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        if (state.status == EntityFormStatus.saved) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                cubit.isEdit
                    ? 'Vendor updated successfully'
                    : 'Vendor created successfully',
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
      buildWhen: (p, c) =>
          (p.status == EntityFormStatus.loading) !=
              (c.status == EntityFormStatus.loading) ||
          (p.status == EntityFormStatus.loadFailed) !=
              (c.status == EntityFormStatus.loadFailed),
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: Text(cubit.isEdit ? 'Edit Vendor' : 'Add New Vendor'),
        ),
        body: switch (state.status) {
          EntityFormStatus.loading =>
            const Center(child: CircularProgressIndicator()),
          EntityFormStatus.loadFailed => ErrorState(
              message: state.error ?? 'Failed to fetch vendor',
              onRetry: cubit.load,
            ),
          _ => _VendorForm(vendor: state.entity),
        },
      ),
    );
  }
}

class _VendorForm extends StatefulWidget {
  final VendorModel? vendor;

  const _VendorForm({this.vendor});

  @override
  State<_VendorForm> createState() => _VendorFormState();
}

class _VendorFormState extends State<_VendorForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.vendor?.name);
  late final _contactPerson =
      TextEditingController(text: widget.vendor?.contactPerson);
  late final _description =
      TextEditingController(text: widget.vendor?.description);
  late final _phone = TextEditingController(text: widget.vendor?.contactNumber);
  late final _email = TextEditingController(text: widget.vendor?.email);
  late final _address = TextEditingController(text: widget.vendor?.address);
  late final _gst = TextEditingController(text: widget.vendor?.gstNumber);
  late final _notes = TextEditingController(text: widget.vendor?.notes);
  late bool _isActive = widget.vendor?.isActive ?? true;

  static final _mobile = RegExp(r'^[6-9]\d{9}$');
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    for (final c in [
      _name,
      _contactPerson,
      _description,
      _phone,
      _email,
      _address,
      _gst,
      _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final request = VendorRequest(
      name: _name.text.trim(),
      description: _text(_description),
      contactPerson: _text(_contactPerson),
      contactNumber: _text(_phone),
      email: _text(_email),
      address: _text(_address),
      gstNumber: _text(_gst),
      notes: _text(_notes),
      isActive: _isActive,
    );
    final repository = sl<PurchaseRepository>();
    final vendor = widget.vendor;
    context.read<_Cubit>().save(
          () => vendor == null
              ? repository.createVendor(request)
              : repository.updateVendor(vendor.id, request),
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
              const SpendSectionTitle('Vendor Details'),
              TextFormField(
                controller: _name,
                enabled: !saving,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Vendor Name *',
                  hintText: 'e.g., RMR Florist',
                  prefixIcon: const Icon(Icons.storefront_outlined),
                  errorText: errors['name'],
                ),
                validator: (v) =>
                    (v?.trim() ?? '').isEmpty ? 'Vendor name is required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contactPerson,
                enabled: !saving,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Contact Person',
                  hintText: 'e.g., Rajan',
                  prefixIcon: const Icon(Icons.person_outline),
                  errorText: errors['contact_person'],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                enabled: !saving,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Brief description about this vendor...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              const SpendSectionTitle('Contact Information'),
              TextFormField(
                controller: _phone,
                enabled: !saving,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  hintText: '10-digit mobile number',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  counterText: '',
                  errorText: errors['contact_number'],
                ),
                validator: (v) {
                  final text = v?.trim() ?? '';
                  if (text.isNotEmpty && !_mobile.hasMatch(text)) {
                    return 'Enter a valid 10-digit Indian mobile number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                enabled: !saving,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email',
                  hintText: 'e.g., vendor@email.com',
                  prefixIcon: const Icon(Icons.email_outlined),
                  errorText: errors['email'],
                ),
                validator: (v) {
                  final text = v?.trim() ?? '';
                  if (text.isNotEmpty && !_emailPattern.hasMatch(text)) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _address,
                enabled: !saving,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Address',
                  hintText: 'Full address...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              const SpendSectionTitle('Additional Information'),
              TextFormField(
                controller: _gst,
                enabled: !saving,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'GST Number',
                  hintText: 'Optional',
                  errorText: errors['gst_number'],
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active Vendor'),
                subtitle: const Text('Inactive vendors are hidden from the purchase form'),
                value: _isActive,
                onChanged: saving ? null : (v) => setState(() => _isActive = v),
              ),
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
                      : Text(widget.vendor == null ? 'Save Vendor' : 'Update Vendor'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
