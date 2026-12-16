import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/booking_model.dart';
import '../../bloc/booking/booking_detail_bloc.dart';
import '../../widgets/common/loading_button.dart';

/// Opens [EditBookingPage] for the booking shown by the [BookingDetailBloc]
/// in [context]. The page shares that bloc, so the detail screen shows the
/// saved changes as soon as the update succeeds.
Future<void> openEditBooking(BuildContext context) {
  final bloc = context.read<BookingDetailBloc>();
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: const FluidWidth(
          maxWidth: Fluid.formMaxWidth,
          child: EditBookingPage(),
        ),
      ),
    ),
  );
}

/// Edit the parts of a booking the backend allows to change after creation:
/// contact details, delivery address, prasadam and notes (web parity).
/// Poojas, dates and amounts are shown read-only.
class EditBookingPage extends StatefulWidget {
  const EditBookingPage({super.key});

  @override
  State<EditBookingPage> createState() => _EditBookingPageState();
}

class _EditBookingPageState extends State<EditBookingPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  bool _prasadamRequired = false;
  bool _initialised = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _initFrom(BookingModel booking) {
    if (_initialised) return;
    _initialised = true;
    _nameController.text = booking.contactName;
    _phoneController.text = booking.contactNumber ?? '';
    _emailController.text = booking.contactEmail ?? '';
    _addressController.text = booking.contactAddress ?? '';
    _notesController.text = booking.notes ?? '';
    _prasadamRequired = booking.prasadamRequired;
  }

  /// Same rule as the backend's update endpoint.
  List<String> _contactReasons(BookingModel booking) => [
        if (booking.balanceAmount > 0) 'pending payment',
        if (booking.items.any((i) => i.isRecurring)) 'recurring poojas',
        if (_prasadamRequired) 'sending prasadam',
      ];

  void _save(BookingModel booking) {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final name = _nameController.text.trim();
    String? orNull(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();

    context.read<BookingDetailBloc>().add(UpdateBookingDetails({
          // contact_name is "sometimes|string" on the backend: omit when empty
          if (name.isNotEmpty) 'contact_name': name,
          'contact_number': orNull(_phoneController),
          'contact_email': orNull(_emailController),
          'contact_address': orNull(_addressController),
          'prasadam_required': _prasadamRequired,
          'notes': orNull(_notesController),
        }));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BookingDetailBloc, BookingDetailState>(
      listener: (context, state) {
        if (state is BookingDetailLoaded && state.updateSuccess) {
          Navigator.of(context).pop();
        }
        if (state is BookingDetailLoaded && state.updateError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.updateError!),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is! BookingDetailLoaded) {
          return Scaffold(
            appBar: AppBar(title: const Text('Edit Booking')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final booking = state.booking;
        _initFrom(booking);
        final reasons = _contactReasons(booking);
        final contactRequired = reasons.isNotEmpty;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Edit Booking'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(20),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(booking.bookingNumber,
                    style: AppTextStyles.caption
                        .copyWith(color: Colors.white70)),
              ),
            ),
          ),
          body: booking.isCancelled
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'This booking has been cancelled and cannot be edited.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _summaryCard(booking),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Contact Details',
                                  style: AppTextStyles.headline3),
                              const SizedBox(height: 8),
                              Text(
                                contactRequired
                                    ? 'Required for ${reasons.join(', ')}'
                                    : 'Optional',
                                style: AppTextStyles.caption.copyWith(
                                  color: contactRequired
                                      ? AppColors.warning
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                  labelText: contactRequired
                                      ? 'Contact Name *'
                                      : 'Contact Name',
                                  prefixIcon: const Icon(Icons.person_outline),
                                ),
                                validator: (v) => contactRequired
                                    ? Validators.required(v, 'Name')
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(10),
                                ],
                                decoration: InputDecoration(
                                  labelText: contactRequired
                                      ? 'Phone Number *'
                                      : 'Phone Number',
                                  prefixIcon: const Icon(Icons.phone_outlined),
                                  prefixText: '+91 ',
                                ),
                                validator: (v) => Validators.indianMobile(v,
                                    required: contactRequired),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  labelText: 'Email (Optional)',
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? null
                                    : Validators.email(v),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _addressController,
                                maxLines: 2,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: InputDecoration(
                                  labelText: _prasadamRequired
                                      ? 'Delivery Address *'
                                      : 'Address (Optional)',
                                  prefixIcon:
                                      const Icon(Icons.location_on_outlined),
                                ),
                                validator: (v) => _prasadamRequired &&
                                        (v == null || v.trim().isEmpty)
                                    ? 'Delivery address is required for sending prasadam'
                                    : null,
                              ),
                              CheckboxListTile(
                                value: _prasadamRequired,
                                onChanged: (v) =>
                                    setState(() => _prasadamRequired = v ?? false),
                                title: const Text('Prasadam Required'),
                                subtitle:
                                    const Text('Prasadam delivery is needed'),
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                              ),
                              TextFormField(
                                controller: _notesController,
                                maxLines: 3,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText: 'Notes (Optional)',
                                  prefixIcon: Icon(Icons.note_outlined),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      LoadingButton(
                        onPressed: () => _save(booking),
                        isLoading: state.isProcessing,
                        label: 'Save Changes',
                        icon: Icons.check,
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _summaryCard(BookingModel booking) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Booking Summary', style: AppTextStyles.headline3),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _kv('Booking Date',
                      booking.bookingDateFormatted ?? booking.bookingDate ?? '-'),
                ),
                Expanded(
                  child:
                      _kv('Total', Formatters.currency(booking.totalAmount)),
                ),
                Expanded(
                  child: _kv(
                    'Balance',
                    Formatters.currency(booking.balanceAmount),
                    color: booking.balanceAmount > 0
                        ? AppColors.error
                        : AppColors.success,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            ...booking.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        [item.poojaName, item.deityName]
                            .whereType<String>()
                            .join(' - '),
                        style: AppTextStyles.body2,
                      ),
                    ),
                    Text(item.frequencyLabel ?? item.frequency,
                        style: AppTextStyles.caption),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(String label, String value, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 2),
        Text(value,
            style: AppTextStyles.subtitle2
                .copyWith(fontWeight: FontWeight.w600, color: color)),
      ],
    );
  }
}
