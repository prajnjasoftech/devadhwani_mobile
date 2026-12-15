import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/models/lookup_models.dart';
import '../../../shared/enums/payment_method.dart';
import '../../bloc/booking/create_booking_bloc.dart';
import '../../bloc/lookup/lookup_bloc.dart';
import '../../widgets/booking/amount_summary_row.dart';
import '../../widgets/booking/beneficiary_list_section.dart';
import '../../widgets/booking/receipt_printer.dart';
import '../../widgets/common/printer_alert.dart';
import '../../widgets/common/loading_button.dart';

class CreateBookingPage extends StatefulWidget {
  const CreateBookingPage({super.key});

  @override
  State<CreateBookingPage> createState() => _CreateBookingPageState();
}

class _CreateBookingPageState extends State<CreateBookingPage> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  // Contact info controllers
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  // Payment controllers
  final _paymentAmountController = TextEditingController();
  final _paymentReferenceController = TextEditingController();
  final _paymentNotesController = TextEditingController();
  String _selectedPaymentMethod = 'cash';
  int? _selectedAccountId;
  // True once the user picks an account themselves; until then the default
  // account for the chosen payment method is pre-selected.
  bool _accountChosenByUser = false;

  // The payment amount follows the total until the user types an amount.
  bool _paymentEditedByUser = false;

  // The contact name follows the first devotee until the user edits it.
  bool _contactNameEditedByUser = false;

  // Monthly type options
  static const List<Map<String, String>> _monthlyTypes = [
    {'value': 'same_date', 'label': 'Same Date Every Month'},
    {'value': 'nakshatra', 'label': "Devotee's Nakshatra"},
    {'value': 'malayalam_weekday_0', 'label': 'First Sunday (മുപ്പട്ട് ഞായര്‍)'},
    {'value': 'malayalam_weekday_1', 'label': 'First Monday (മുപ്പട്ട് തിങ്കള്‍)'},
    {'value': 'malayalam_weekday_2', 'label': 'First Tuesday (മുപ്പട്ട് ചൊവ്വ)'},
    {'value': 'malayalam_weekday_3', 'label': 'First Wednesday (മുപ്പട്ട് ബുധന്‍)'},
    {'value': 'malayalam_weekday_4', 'label': 'First Thursday (മുപ്പട്ട് വ്യാഴം)'},
    {'value': 'malayalam_weekday_5', 'label': 'First Friday (മുപ്പട്ട് വെള്ളി)'},
    {'value': 'malayalam_weekday_6', 'label': 'First Saturday (മുപ്പട്ട് ശനി)'},
    {'value': 'pooja_schedule', 'label': "Pooja's Fixed Schedule"},
  ];

  static const List<String> _weekDays = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday'
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    _paymentAmountController.dispose();
    _paymentReferenceController.dispose();
    _paymentNotesController.dispose();
    super.dispose();
  }

  void _syncContactToBloc() {
    context.read<CreateBookingBloc>().add(UpdateContactInfo(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          // Always send the current text (empty included): copyWith treats
          // null as "unchanged", so a cleared field would otherwise stay set.
          email: _emailController.text.trim(),
          address: _addressController.text.trim(),
        ));
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  void _submit() {
    final state = context.read<CreateBookingBloc>().state;
    final paymentAmount = double.tryParse(_paymentAmountController.text) ?? 0;
    final contactReasons = state.contactRequiredReasons(paymentAmount);
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    // Validate pooja selection
    if (state.poojaId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a pooja'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Contact details are required for a balance, recurring poojas or
    // prasadam delivery (same rule as the backend).
    if (contactReasons.isNotEmpty && (name.isEmpty || phone.isEmpty)) {
      _showError(
          'Contact name and number are required for ${contactReasons.join(', ')}');
      return;
    }
    if (phone.isNotEmpty && !Validators.isValidIndianMobile(phone)) {
      _showError('Enter a valid 10-digit mobile number (starting with 6-9)');
      return;
    }
    if (state.prasadamRequired && _addressController.text.trim().isEmpty) {
      _showError('Delivery address is required for sending prasadam');
      return;
    }

    // Validate devotees if required
    if (state.devoteeRequired && state.beneficiaries.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one devotee'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Validate recurring booking end date
    if (state.frequency != 'once' && state.endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End date is required for recurring bookings'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Validate account if payment is made
    final lookupState = context.read<LookupBloc>().state;
    final accountMatchesMethod = lookupState is! LookupLoaded ||
        lookupState
            .accountsForMethod(_selectedPaymentMethod)
            .any((a) => a.id == _selectedAccountId);
    if (paymentAmount > 0 &&
        (_selectedAccountId == null || !accountMatchesMethod)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an account for payment'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Sync contact info
    _syncContactToBloc();

    // Sync payment info (always, so clearing the amount also clears it in
    // the bloc; toJson only sends payment fields when the amount is > 0)
    {
      context.read<CreateBookingBloc>().add(SetPaymentInfo(
            amount: paymentAmount,
            method: _selectedPaymentMethod,
            accountId: _selectedAccountId,
            reference: _paymentReferenceController.text.trim().isNotEmpty
                ? _paymentReferenceController.text.trim()
                : null,
            notes: _paymentNotesController.text.trim().isNotEmpty
                ? _paymentNotesController.text.trim()
                : null,
          ));
    }

    // Sync notes
    if (_notesController.text.trim().isNotEmpty) {
      context
          .read<CreateBookingBloc>()
          .add(UpdateNotes(_notesController.text.trim()));
    }

    context.read<CreateBookingBloc>().add(SubmitBooking());
  }

  static const List<String> _malayalamWeekDays = [
    'ഞായർ',
    'തിങ്കൾ',
    'ചൊവ്വ',
    'ബുധൻ',
    'വ്യാഴം',
    'വെള്ളി',
    'ശനി',
  ];

  PoojaModel? _selectedPooja(BuildContext context, CreateBookingState state) {
    final lookup = context.read<LookupBloc>().state;
    if (lookup is! LookupLoaded || state.poojaId == null) return null;
    return lookup.getPoojaById(state.poojaId!);
  }

  /// The backend schedules nakshatra-based monthly poojas from the first
  /// devotee's nakshatra.
  static bool _firstDevoteeHasNakshatra(CreateBookingState state) =>
      state.beneficiaries.isNotEmpty &&
      state.beneficiaries.first.nakshathraId != null;

  /// What the chosen weekly/monthly option means, in English and Malayalam.
  String _scheduleDescription(BuildContext context, CreateBookingState state) {
    final start = state.startDate;
    if (state.frequency == 'weekly') {
      final day = state.weeklyDay ?? start.weekday % 7;
      return 'Every ${_weekDays[day]} (ആഴ്ചതോറും ${_malayalamWeekDays[day]})';
    }
    final type = state.monthlyType ?? 'same_date';
    if (type == 'same_date') {
      return 'On day ${start.day} of every month '
          '(ഓരോ മാസവും ${start.day}-ആം തീയതി)';
    }
    if (type == 'nakshatra') {
      final star = _firstDevoteeHasNakshatra(state)
          ? state.beneficiaries.first.nakshathraDisplay
          : null;
      return star != null
          ? 'On the 2nd day of $star nakshatra in each Malayalam month'
          : 'Select the first devotee\'s nakshatra below';
    }
    if (type.startsWith('malayalam_weekday_')) {
      final day = int.tryParse(type.split('_').last) ?? 0;
      return 'On the first ${_weekDays[day]} of each Malayalam month '
          '(മുപ്പട്ട് ${_malayalamWeekDays[day]} – Chingam, Kanni, …)';
    }
    if (type == 'pooja_schedule') {
      final next = _selectedPooja(context, state)?.nextPoojaDateTime;
      return next != null
          ? 'On the temple\'s fixed schedule – next on ${Formatters.date(next)}'
          : 'This pooja has no fixed schedule';
    }
    return '';
  }

  static String _amountText(double amount) {
    if (amount <= 0) return '';
    return amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
  }

  /// Booking saved: print the receipt if a printer is connected (the web
  /// prints automatically), then offer the next step.
  Future<void> _onBookingCreated(BookingModel booking) async {
    // A new booking answers any earlier printer alert; if this receipt
    // can't print either, printBooking raises a fresh one.
    PrinterAlert.clear();
    ReceiptPrinter.printBooking(context, booking, auto: true);
    final next = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: AppColors.success, size: 48),
        title: const Text('Booking Created'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Booking No: ${booking.bookingNumber}',
                style: AppTextStyles.subtitle2),
            const SizedBox(height: 4),
            Text('Total: ${Formatters.currency(booking.totalAmount)}'),
            if (booking.balanceAmount > 0)
              Text(
                'Balance: ${Formatters.currency(booking.balanceAmount)}',
                style: const TextStyle(color: AppColors.error),
              ),
          ],
        ),
        actionsOverflowDirection: VerticalDirection.down,
        actionsOverflowButtonSpacing: 4,
        actions: [
          OutlinedButton.icon(
            onPressed: () => ReceiptPrinter.printBooking(dialogContext, booking),
            icon: const Icon(Icons.print),
            label: const Text('Print Receipt'),
          ),
          OutlinedButton.icon(
            onPressed: () =>
                ReceiptPrinter.saveBookingPdf(dialogContext, booking),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Save as PDF'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, 'same'),
            child: const Text('Same Contact'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, 'new'),
            child: const Text('New Booking'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, 'view'),
            child: const Text('View Booking'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (next == 'view') {
      context.go('/bookings/${booking.id}');
    } else {
      _resetForm(keepContact: next == 'same');
    }
  }

  /// Clear the form for another booking; "Same Contact" keeps the contact.
  void _resetForm({required bool keepContact}) {
    PrinterAlert.clear();
    context
        .read<CreateBookingBloc>()
        .add(ResetBookingForm(keepContact: keepContact));
    setState(() {
      if (!keepContact) {
        _nameController.clear();
        _phoneController.clear();
        _emailController.clear();
        _addressController.clear();
      }
      _notesController.clear();
      _paymentAmountController.clear();
      _paymentReferenceController.clear();
      _paymentNotesController.clear();
      _selectedPaymentMethod = 'cash';
      _selectedAccountId = null;
      _accountChosenByUser = false;
      _paymentEditedByUser = false;
      _contactNameEditedByUser = keepContact;
    });
    _scrollController.jumpTo(0);
  }

  /// Apply the selected pooja's defaults, as the web form does: its deity (or
  /// the main deity), its usual frequency, and its next fixed date.
  void _applyPoojaDefaults(PoojaModel pooja, List<DeityModel> deities) {
    final bloc = context.read<CreateBookingBloc>();
    DeityModel? deity;
    if (pooja.deityId != null) {
      deity = deities.where((d) => d.id == pooja.deityId).firstOrNull;
    }
    deity ??= deities.where((d) => d.isMain).firstOrNull;
    bloc.add(deity != null
        ? UpdateDeitySelection(deityId: deity.id, deityName: deity.name)
        : const UpdateDeitySelection(deityId: null));

    const frequencies = ['once', 'daily', 'weekly', 'monthly'];
    final frequency =
        frequencies.contains(pooja.frequency) ? pooja.frequency! : 'once';
    bloc.add(UpdateFrequency(frequency));
    if (frequency == 'monthly') bloc.add(const UpdateMonthlyType('same_date'));

    final next = pooja.nextPoojaDateTime;
    final now = DateTime.now();
    if (next != null && !next.isBefore(DateTime(now.year, now.month, now.day))) {
      bloc.add(UpdateDates(startDate: next));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CreateBookingBloc, CreateBookingState>(
      listenWhen: (prev, curr) =>
          prev.createdBooking != curr.createdBooking ||
          prev.error != curr.error ||
          prev.contactName != curr.contactName ||
          prev.contactNumber != curr.contactNumber ||
          prev.totalAmount != curr.totalAmount ||
          prev.beneficiaries != curr.beneficiaries,
      listener: (context, state) {
        if (state.createdBooking != null) {
          _onBookingCreated(state.createdBooking!);
          return;
        }
        // Payment amount starts at the full total (web parity)
        if (!_paymentEditedByUser) {
          final text = _amountText(state.totalAmount);
          if (_paymentAmountController.text != text) {
            _paymentAmountController.text = text;
            setState(() {});
          }
        }
        // Contact name follows the first devotee until edited by the user
        if (!_contactNameEditedByUser &&
            state.beneficiaries.isNotEmpty &&
            state.beneficiaries.first.name.trim().isNotEmpty &&
            _nameController.text != state.beneficiaries.first.name) {
          _nameController.text = state.beneficiaries.first.name;
          _syncContactToBloc();
        }
        if (state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.error!),
              backgroundColor: AppColors.error,
            ),
          );
        }
        // Update contact fields if auto-filled
        if (state.contactName.isNotEmpty &&
            _nameController.text != state.contactName) {
          _nameController.text = state.contactName;
        }
        if (state.contactNumber.isNotEmpty &&
            _phoneController.text != state.contactNumber) {
          _phoneController.text = state.contactNumber;
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('New Booking'),
          ),
          body: Form(
            key: _formKey,
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Card 1: Pooja Details
                  _buildPoojaDetailsCard(context, state),
                  const SizedBox(height: 16),

                  // Card 2: Devotee Details
                  _buildDevoteeDetailsCard(context, state),
                  const SizedBox(height: 16),

                  // Card 3: Payment & Contact
                  _buildPaymentContactCard(context, state),
                  const SizedBox(height: 24),

                  // Submit button (enabled if pooja selected, validation done in _submit)
                  LoadingButton(
                    onPressed: state.poojaId != null ? _submit : null,
                    isLoading: state.isSubmitting,
                    label: 'Create Booking',
                    icon: Icons.check,
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPoojaDetailsCard(
      BuildContext context, CreateBookingState state) {
    return BlocBuilder<LookupBloc, LookupState>(
      builder: (context, lookupState) {
        final poojas =
            lookupState is LookupLoaded ? lookupState.poojas : <PoojaModel>[];
        final deities =
            lookupState is LookupLoaded ? lookupState.deities : <DeityModel>[];

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.temple_hindu, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text('Pooja Details', style: AppTextStyles.headline3),
                  ],
                ),
                const SizedBox(height: 16),

                // Pooja dropdown
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: 'Select Pooja *',
                    prefixIcon: Icon(Icons.auto_awesome),
                  ),
                  value: state.poojaId,
                  items: poojas.map((p) {
                    return DropdownMenuItem<int>(
                      value: p.id,
                      // ★ marks poojas this temple has booked before
                      child: Text(
                          '${p.bookingCount > 0 ? '★ ' : ''}${p.name} (${Formatters.currency(p.price)})'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      final pooja = poojas.firstWhere((p) => p.id == value);
                      context.read<CreateBookingBloc>().add(UpdatePoojaSelection(
                            poojaId: value,
                            poojaName: pooja.name,
                            unitAmount: pooja.price,
                            devoteeRequired: pooja.devoteeRequired,
                          ));
                      _applyPoojaDefaults(pooja, deities);
                    }
                  },
                  validator: (v) =>
                      v == null ? 'Please select a pooja' : null,
                ),
                const SizedBox(height: 16),

                // Deity dropdown
                DropdownButtonFormField<int?>(
                  decoration: const InputDecoration(
                    labelText: 'Select Deity (Optional)',
                    prefixIcon: Icon(Icons.brightness_5),
                  ),
                  value: state.deityId,
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('General'),
                    ),
                    ...deities.map((d) {
                      return DropdownMenuItem<int?>(
                        value: d.id,
                        child: Text(d.name),
                      );
                    }),
                  ],
                  onChanged: (value) {
                    final deity =
                        value != null ? deities.firstWhere((d) => d.id == value) : null;
                    context.read<CreateBookingBloc>().add(UpdateDeitySelection(
                          deityId: value,
                          deityName: deity?.name,
                        ));
                  },
                ),
                const SizedBox(height: 16),

                // Frequency and Start Date row
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Frequency',
                          prefixIcon: Icon(Icons.repeat),
                        ),
                        value: state.frequency,
                        items: const [
                          DropdownMenuItem(value: 'once', child: Text('One Time')),
                          DropdownMenuItem(value: 'daily', child: Text('Daily')),
                          DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                          DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            context
                                .read<CreateBookingBloc>()
                                .add(UpdateFrequency(value));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: () => _selectDate(context, isStart: true),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Start Date',
                            prefixIcon: Icon(Icons.calendar_today),
                          ),
                          child: Text(Formatters.date(state.startDate)),
                        ),
                      ),
                    ),
                  ],
                ),

                // End date (if recurring)
                if (state.frequency != 'once') ...[
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => _selectDate(context, isStart: false),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'End Date *',
                        prefixIcon: const Icon(Icons.event),
                        suffixIcon: state.endDate != null
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  context
                                      .read<CreateBookingBloc>()
                                      .add(const UpdateDates(clearEndDate: true));
                                },
                              )
                            : null,
                      ),
                      child: Text(
                        state.endDate != null
                            ? Formatters.date(state.endDate!)
                            : 'Select End Date',
                        style: state.endDate == null
                            ? TextStyle(color: AppColors.textHint)
                            : null,
                      ),
                    ),
                  ),
                ],

                // Weekly day selector
                if (state.frequency == 'weekly') ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    decoration: const InputDecoration(
                      labelText: 'Day of Week',
                      prefixIcon: Icon(Icons.today),
                    ),
                    value: state.weeklyDay ?? state.startDate.weekday % 7,
                    items: _weekDays.asMap().entries.map((entry) {
                      return DropdownMenuItem<int>(
                        value: entry.key,
                        child: Text(entry.value),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        context
                            .read<CreateBookingBloc>()
                            .add(UpdateWeeklyDay(value));
                      }
                    },
                  ),
                ],

                // Monthly type selector
                if (state.frequency == 'monthly') ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Monthly Recurrence Type',
                      prefixIcon: Icon(Icons.date_range),
                    ),
                    value: state.monthlyType ?? 'same_date',
                    isExpanded: true,
                    items: _monthlyTypes.map((type) {
                      final value = type['value']!;
                      // Grey out options that can't apply yet (web parity)
                      final disabledReason = value == 'nakshatra' &&
                              !_firstDevoteeHasNakshatra(state)
                          ? ' (add devotee nakshatra first)'
                          : value == 'pooja_schedule' &&
                                  _selectedPooja(context, state)
                                          ?.nextPoojaDate ==
                                      null
                              ? ' (pooja has no fixed schedule)'
                              : '';
                      return DropdownMenuItem<String>(
                        value: value,
                        enabled: disabledReason.isEmpty,
                        child: Text(
                          '${type['label']}$disabledReason',
                          overflow: TextOverflow.ellipsis,
                          style: disabledReason.isEmpty
                              ? null
                              : TextStyle(color: AppColors.textHint),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        context
                            .read<CreateBookingBloc>()
                            .add(UpdateMonthlyType(value));
                      }
                    },
                  ),
                ],

                // Plain-language description of the schedule
                if (state.frequency == 'weekly' ||
                    state.frequency == 'monthly') ...[
                  const SizedBox(height: 8),
                  _ScheduleInfo(
                    text: _scheduleDescription(context, state),
                  ),
                ],

                // Quantity
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quantity',
                            style: AppTextStyles.caption,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: state.quantity > 1
                                    ? () {
                                        context.read<CreateBookingBloc>().add(
                                            UpdateQuantity(state.quantity - 1));
                                      }
                                    : null,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppColors.divider),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${state.quantity}',
                                  style: AppTextStyles.subtitle1,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () {
                                  context.read<CreateBookingBloc>().add(
                                      UpdateQuantity(state.quantity + 1));
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (state.unitAmount > 0)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Unit Price', style: AppTextStyles.caption),
                          const SizedBox(height: 4),
                          Text(
                            Formatters.currency(state.unitAmount),
                            style: AppTextStyles.subtitle1,
                          ),
                        ],
                      ),
                  ],
                ),

                // Amount summary
                const SizedBox(height: 16),
                const AmountSummaryRow(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDevoteeDetailsCard(
      BuildContext context, CreateBookingState state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.people, color: AppColors.primary),
                const SizedBox(width: 8),
                Text('Devotee Details', style: AppTextStyles.headline3),
              ],
            ),
            const SizedBox(height: 16),
            const BeneficiaryListSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentContactCard(
      BuildContext context, CreateBookingState state) {
    return BlocBuilder<LookupBloc, LookupState>(
      builder: (context, lookupState) {
        // Only offer methods with an account behind them, and only the
        // accounts that match the chosen method (same as the web UI).
        final methods = lookupState is LookupLoaded
            ? lookupState.bookingPaymentMethods
            : const [PaymentMethod.cash, PaymentMethod.bankTransfer];
        final accounts = lookupState is LookupLoaded
            ? lookupState.accountsForMethod(_selectedPaymentMethod)
            : <AccountModel>[];
        if (!_accountChosenByUser &&
            _selectedAccountId == null &&
            lookupState is LookupLoaded) {
          // Pre-select the default account (no setState: read below in
          // this same build).
          _selectedAccountId = lookupState
              .defaultBookingAccountForMethod(_selectedPaymentMethod)
              ?.id;
        }
        // The dropdown asserts that its value is one of its items.
        final selectedAccountId =
            accounts.any((a) => a.id == _selectedAccountId)
                ? _selectedAccountId
                : null;

        final paymentAmount =
            double.tryParse(_paymentAmountController.text) ?? 0;

        // Contact details are optional only when none of the backend's
        // reasons apply (balance left, recurring pooja, prasadam delivery)
        final contactReasons = state.contactRequiredReasons(paymentAmount);
        final contactRequired = contactReasons.isNotEmpty;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.payment, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text('Payment & Contact', style: AppTextStyles.headline3),
                  ],
                ),
                const SizedBox(height: 16),

                // Total amount display
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Amount', style: AppTextStyles.subtitle1),
                      Text(
                        Formatters.currency(state.totalAmount),
                        style: AppTextStyles.headline3.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Payment amount with Full button
                TextFormField(
                  controller: _paymentAmountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Payment Amount',
                    prefixIcon: const Icon(Icons.currency_rupee),
                    suffixIcon: TextButton(
                      onPressed: () {
                        _paymentAmountController.text =
                            _amountText(state.totalAmount);
                        // Follow the total again from now on
                        setState(() => _paymentEditedByUser = false);
                      },
                      child: const Text('Full'),
                    ),
                  ),
                  onChanged: (_) =>
                      setState(() => _paymentEditedByUser = true),
                ),
                const SizedBox(height: 12),

                // Balance display
                if (paymentAmount > 0)
                  BalanceDisplay(
                    totalAmount: state.totalAmount,
                    paymentAmount: paymentAmount,
                  ),
                const SizedBox(height: 16),

                // Payment method
                const Text('Payment Method', style: AppTextStyles.subtitle2),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: methods.map((method) {
                    return ChoiceChip(
                      label: Text(method.displayName),
                      selected: _selectedPaymentMethod == method.apiValue,
                      onSelected: (_) {
                        setState(() {
                          _selectedPaymentMethod = method.apiValue;
                          // Auto-select account
                          if (lookupState is LookupLoaded) {
                            final account = lookupState
                                .defaultBookingAccountForMethod(method.apiValue);
                            _selectedAccountId = account?.id;
                            _accountChosenByUser = false;
                          }
                        });
                      },
                      avatar: Icon(method.icon, size: 18),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Account selection
                DropdownButtonFormField<int>(
                  decoration: InputDecoration(
                    labelText: paymentAmount > 0 ? 'Account *' : 'Account',
                    prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                  ),
                  value: selectedAccountId,
                  items: accounts.map((a) {
                    return DropdownMenuItem<int>(
                      value: a.id,
                      child: Row(
                        children: [
                          Icon(
                            a.accountType == 'cash'
                                ? Icons.payments_outlined
                                : Icons.account_balance,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Text(a.displayName),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedAccountId = value;
                      _accountChosenByUser = true;
                    });
                  },
                ),

                const Divider(height: 32),

                // Prasadam checkbox
                CheckboxListTile(
                  value: state.prasadamRequired,
                  onChanged: (value) {
                    context.read<CreateBookingBloc>().add(
                        UpdateContactInfo(prasadamRequired: value ?? false));
                  },
                  title: const Text('Prasadam Required'),
                  subtitle: const Text('Prasadam delivery is needed'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                const SizedBox(height: 16),

                // Whether contact details are needed, and why
                Container(
                  padding: const EdgeInsets.all(8),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: (contactRequired ? AppColors.warning : AppColors.info)
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16,
                          color: contactRequired
                              ? AppColors.warning
                              : AppColors.info),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          contactRequired
                              ? 'Contact details required for ${contactReasons.join(', ')}'
                              : 'Contact details are optional',
                          style: AppTextStyles.caption.copyWith(
                              color: contactRequired
                                  ? AppColors.warning
                                  : AppColors.info),
                        ),
                      ),
                    ],
                  ),
                ),

                // Contact name
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: contactRequired ? 'Contact Name *' : 'Contact Name (Optional)',
                    prefixIcon: const Icon(Icons.person_outline),
                    hintText: state.beneficiaries.isNotEmpty
                        ? 'Auto-filled from first devotee'
                        : null,
                  ),
                  validator: contactRequired ? (v) => Validators.required(v, 'Name') : null,
                  onChanged: (v) {
                    // Typing stops the auto-fill from the first devotee;
                    // clearing the field turns it back on.
                    _contactNameEditedByUser = v.trim().isNotEmpty;
                    _syncContactToBloc();
                  },
                ),
                const SizedBox(height: 16),

                // Contact phone
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: InputDecoration(
                    labelText: contactRequired ? 'Phone Number *' : 'Phone Number (Optional)',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    prefixText: '+91 ',
                  ),
                  validator: (v) =>
                      Validators.indianMobile(v, required: contactRequired),
                  onChanged: (v) => _syncContactToBloc(),
                ),
                const SizedBox(height: 16),

                // Address
                TextFormField(
                  controller: _addressController,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: state.prasadamRequired
                        ? 'Delivery Address *'
                        : 'Address (Optional)',
                    hintText: state.prasadamRequired
                        ? 'Full delivery address for prasadam'
                        : null,
                    prefixIcon: const Icon(Icons.location_on_outlined),
                  ),
                  validator: (v) =>
                      state.prasadamRequired && (v == null || v.trim().isEmpty)
                          ? 'Delivery address is required for sending prasadam'
                          : null,
                  onChanged: (v) => _syncContactToBloc(),
                ),
                const SizedBox(height: 16),

                // Notes
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Notes (Optional)',
                    prefixIcon: Icon(Icons.note_outlined),
                    hintText: 'Special instructions...',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _selectDate(BuildContext context, {required bool isStart}) async {
    final state = context.read<CreateBookingBloc>().state;
    final initialDate = isStart ? state.startDate : (state.endDate ?? state.startDate.add(const Duration(days: 7)));
    final firstDate = isStart ? DateTime.now() : state.startDate.add(const Duration(days: 1));

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );

    if (date != null) {
      context.read<CreateBookingBloc>().add(UpdateDates(
            startDate: isStart ? date : null,
            endDate: isStart ? null : date,
          ));
    }
  }
}

/// Small info box describing the chosen recurrence.
class _ScheduleInfo extends StatelessWidget {
  final String text;

  const _ScheduleInfo({required this.text});

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.info.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.event_repeat, size: 16, color: AppColors.info),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.caption.copyWith(color: AppColors.info),
            ),
          ),
        ],
      ),
    );
  }
}
