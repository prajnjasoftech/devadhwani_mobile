import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/nakshatra_names.dart';
import '../../../data/models/lookup_models.dart';
import '../../bloc/booking/create_booking_bloc.dart';
import '../../bloc/lookup/lookup_bloc.dart';
import '../common/printer_alert.dart';
import 'devotee_autocomplete_field.dart';

class BeneficiaryListSection extends StatelessWidget {
  const BeneficiaryListSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CreateBookingBloc, CreateBookingState>(
      buildWhen: (prev, curr) =>
          prev.beneficiaries != curr.beneficiaries ||
          prev.devoteeRequired != curr.devoteeRequired,
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title and add button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text('Devotee Details', style: AppTextStyles.subtitle1),
                    if (state.devoteeRequired) ...[
                      const SizedBox(width: 4),
                      Text('*',
                          style: TextStyle(
                              color: AppColors.error,
                              fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
                TextButton.icon(
                  onPressed: () => _showAddBeneficiaryDialog(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Devotee'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Search field
            DevoteeAutocompleteField(
              onDevoteeSelected: (devotee) {
                // Adding a devotee answers any earlier printer alert.
                PrinterAlert.clear();
                context
                    .read<CreateBookingBloc>()
                    .add(AddBeneficiaryFromDevotee(devotee));
              },
            ),
            const SizedBox(height: 16),

            // Beneficiary list
            if (state.beneficiaries.isEmpty) ...[
              if (state.devoteeRequired)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.warning.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: AppColors.warning),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'This pooja requires devotee details. Please add at least one devotee.',
                          style: AppTextStyles.body2,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.person_outline,
                          color: AppColors.textHint, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'No devotees added. Search above or tap "Add Devotee".',
                          style: AppTextStyles.caption,
                        ),
                      ),
                    ],
                  ),
                ),
            ] else
              ...state.beneficiaries.asMap().entries.map((entry) {
                final index = entry.key;
                final beneficiary = entry.value;
                return _BeneficiaryCard(
                  index: index,
                  beneficiary: beneficiary,
                  onRemove: () {
                    context
                        .read<CreateBookingBloc>()
                        .add(RemoveBeneficiary(index));
                  },
                  onUseAsContact: () {
                    context
                        .read<CreateBookingBloc>()
                        .add(AutoFillContactFromBeneficiary(index));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                            'Contact name updated to "${beneficiary.name}"'),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                );
              }),
          ],
        );
      },
    );
  }

  void _showAddBeneficiaryDialog(BuildContext context) {
    final lookupState = context.read<LookupBloc>().state;
    if (lookupState is! LookupLoaded) return;

    showDialog(
      context: context,
      builder: (_) => _AddBeneficiaryDialog(
        nakshatras: lookupState.nakshatras,
        onAdd: (beneficiary) {
          PrinterAlert.clear();
          context.read<CreateBookingBloc>().add(AddManualBeneficiary(beneficiary));
        },
      ),
    );
  }
}

class _BeneficiaryCard extends StatelessWidget {
  final int index;
  final BeneficiaryInput beneficiary;
  final VoidCallback onRemove;
  final VoidCallback onUseAsContact;

  const _BeneficiaryCard({
    required this.index,
    required this.beneficiary,
    required this.onRemove,
    required this.onUseAsContact,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primary.withOpacity(0.1),
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          beneficiary.name,
                          style: AppTextStyles.subtitle1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (beneficiary.devoteeId != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.info.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Saved',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.info,
                              fontSize: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (beneficiary.nakshathraDisplay != null ||
                      (beneficiary.gothram != null &&
                          beneficiary.gothram!.isNotEmpty))
                    Text(
                      [
                        if (beneficiary.nakshathraDisplay != null)
                          beneficiary.nakshathraDisplay,
                        if (beneficiary.gothram != null &&
                            beneficiary.gothram!.isNotEmpty)
                          beneficiary.gothram,
                      ].join(' | '),
                      style: AppTextStyles.caption,
                    ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, size: 20),
              onSelected: (value) {
                if (value == 'contact') {
                  onUseAsContact();
                } else if (value == 'remove') {
                  onRemove();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'contact',
                  child: Row(
                    children: [
                      Icon(Icons.person, size: 18),
                      SizedBox(width: 8),
                      Text('Use as Contact'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'remove',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                      SizedBox(width: 8),
                      Text('Remove', style: TextStyle(color: AppColors.error)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AddBeneficiaryDialog extends StatefulWidget {
  final List<NakshatraModel> nakshatras;
  final Function(BeneficiaryInput) onAdd;

  const _AddBeneficiaryDialog({
    required this.nakshatras,
    required this.onAdd,
  });

  @override
  State<_AddBeneficiaryDialog> createState() => _AddBeneficiaryDialogState();
}

class _AddBeneficiaryDialogState extends State<_AddBeneficiaryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _gothramController = TextEditingController();
  int? _selectedNakshathraId;
  String? _selectedNakshathraName;
  String? _selectedNakshathraMalayalam;

  @override
  void dispose() {
    _nameController.dispose();
    _gothramController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      widget.onAdd(BeneficiaryInput(
        name: _nameController.text.trim(),
        nakshathraId: _selectedNakshathraId,
        nakshathraName: _selectedNakshathraName,
        nakshathraMalayalamName: _selectedNakshathraMalayalam,
        gothram: _gothramController.text.trim().isNotEmpty
            ? _gothramController.text.trim()
            : null,
      ));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Devotee'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Name *',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                decoration: const InputDecoration(
                  labelText: 'Nakshatra',
                  prefixIcon: Icon(Icons.star_outline),
                ),
                isExpanded: true,
                value: _selectedNakshathraId,
                // Malayalam first, the English name after it in grey.
                selectedItemBuilder: (context) => widget.nakshatras
                    .map((n) => Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            nakshatraForDisplay(
                                    malayalam: n.malayalamName,
                                    name: n.name) ??
                                n.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                items: widget.nakshatras.map((n) {
                  final ml = nakshatraForDisplay(
                      malayalam: n.malayalamName, name: n.name);
                  return DropdownMenuItem<int>(
                    value: n.id,
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: ml ?? n.name),
                        if (ml != null && ml != n.name)
                          TextSpan(
                            text: '   ${n.name}',
                            style: AppTextStyles.caption,
                          ),
                      ]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  final nakshatra = value != null
                      ? widget.nakshatras.firstWhere((n) => n.id == value)
                      : null;
                  setState(() {
                    _selectedNakshathraId = value;
                    _selectedNakshathraName = nakshatra?.name;
                    _selectedNakshathraMalayalam = nakshatra?.malayalamName;
                  });
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _gothramController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Gothram',
                  prefixIcon: Icon(Icons.account_tree_outlined),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Add'),
        ),
      ],
    );
  }
}
