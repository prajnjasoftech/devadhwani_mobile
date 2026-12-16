import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/models/lookup_models.dart';
import '../../../shared/enums/payment_method.dart';
import '../../bloc/booking/booking_detail_bloc.dart';
import '../../bloc/lookup/lookup_bloc.dart';
import '../../widgets/common/loading_button.dart';

/// What [AddPaymentPage] returns when a payment has been recorded.
class AddPaymentResult {
  /// The booking reloaded after the payment (updated balance).
  final BookingModel booking;
  final BookingPaymentModel payment;

  const AddPaymentResult(this.booking, this.payment);
}

/// Opens [AddPaymentPage] for [bookingId] on top of the current screen and
/// returns the result once a payment is recorded (null if cancelled).
Future<AddPaymentResult?> openAddPayment(BuildContext context, int bookingId) {
  return Navigator.of(context).push<AddPaymentResult>(
    MaterialPageRoute(
      builder: (_) => BlocProvider(
        create: (_) =>
            GetIt.instance<BookingDetailBloc>()..add(LoadBookingDetail(bookingId)),
        child: FluidWidth(
          maxWidth: Fluid.formMaxWidth,
          child: AddPaymentPage(bookingId: bookingId),
        ),
      ),
    ),
  );
}

class AddPaymentPage extends StatefulWidget {
  final int bookingId;

  const AddPaymentPage({super.key, required this.bookingId});

  @override
  State<AddPaymentPage> createState() => _AddPaymentPageState();
}

class _AddPaymentPageState extends State<AddPaymentPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();
  final _notesController = TextEditingController();
  PaymentMethod _selectedMethod = PaymentMethod.cash;
  int? _selectedAccountId;

  @override
  void initState() {
    super.initState();
    // Auto-select account based on default payment method
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _autoSelectAccount();
    });
  }

  void _autoSelectAccount() {
    final lookupState = context.read<LookupBloc>().state;
    if (lookupState is LookupLoaded) {
      final account =
          lookupState.defaultBookingAccountForMethod(_selectedMethod.apiValue);
      if (account != null) {
        setState(() => _selectedAccountId = account.id);
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final lookupState = context.read<LookupBloc>().state;
      final validAccount = lookupState is! LookupLoaded ||
          lookupState
              .accountsForMethod(_selectedMethod.apiValue)
              .any((a) => a.id == _selectedAccountId);
      if (_selectedAccountId == null || !validAccount) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select an account'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      final data = {
        'amount': double.parse(_amountController.text),
        'payment_method': _selectedMethod.apiValue,
        'account_id': _selectedAccountId,
        if (_referenceController.text.isNotEmpty)
          'reference_number': _referenceController.text.trim(),
        if (_notesController.text.isNotEmpty)
          'notes': _notesController.text.trim(),
      };

      context.read<BookingDetailBloc>().add(AddPaymentToBooking(data));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BookingDetailBloc, BookingDetailState>(
      listener: (context, state) {
        if (state is BookingDetailLoaded && state.paymentSuccess) {
          // Hand the result back: the caller (booking detail or the list)
          // has its own bloc, so it reloads and prints the receipt.
          Navigator.of(context).pop(
            state.lastPayment != null
                ? AddPaymentResult(state.booking, state.lastPayment!)
                : null,
          );
        }
      },
      builder: (context, state) {
        double balanceAmount = 0;
        if (state is BookingDetailLoaded) {
          balanceAmount = state.booking.balanceAmount;
        }

        return BlocBuilder<LookupBloc, LookupState>(
          builder: (context, lookupState) {
            // Only offer methods with an account behind them, and only the
            // accounts that match the chosen method (same as the web UI).
            final methods = lookupState is LookupLoaded
                ? lookupState.bookingPaymentMethods
                : const [PaymentMethod.cash, PaymentMethod.bankTransfer];
            final accounts = lookupState is LookupLoaded
                ? lookupState.accountsForMethod(_selectedMethod.apiValue)
                : <AccountModel>[];
            // The dropdown asserts that its value is one of its items.
            final selectedAccountId =
                accounts.any((a) => a.id == _selectedAccountId)
                    ? _selectedAccountId
                    : null;

            return Scaffold(
              appBar: AppBar(
                title: const Text('Add Payment'),
              ),
              body: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Balance info
                    Card(
                      color: AppColors.warning.withOpacity(0.1),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const Icon(Icons.account_balance_wallet,
                                color: AppColors.warning),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Balance Due',
                                    style: AppTextStyles.caption),
                                Text(
                                  Formatters.currency(balanceAmount),
                                  style: AppTextStyles.headline3.copyWith(
                                    color: AppColors.warning,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Amount field
                    TextFormField(
                      controller: _amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'^\d+\.?\d{0,2}')),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Payment Amount *',
                        prefixIcon: const Icon(Icons.currency_rupee),
                        suffixIcon: TextButton(
                          onPressed: () {
                            _amountController.text =
                                balanceAmount.toStringAsFixed(2);
                          },
                          child: const Text('Full'),
                        ),
                      ),
                      validator: (value) {
                        final required =
                            Validators.positiveNumber(value, 'Amount');
                        if (required != null) return required;

                        final amount = double.tryParse(value ?? '');
                        if (amount != null && amount > balanceAmount) {
                          return 'Amount cannot exceed balance';
                        }
                        return null;
                      },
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
                          selected: _selectedMethod == method,
                          onSelected: (_) {
                            setState(() {
                              _selectedMethod = method;
                              // Smart auto-select account
                              if (lookupState is LookupLoaded) {
                                final account = lookupState
                                    .defaultBookingAccountForMethod(
                                        method.apiValue);
                                _selectedAccountId = account?.id;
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
                      decoration: const InputDecoration(
                        labelText: 'Account *',
                        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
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
                        setState(() => _selectedAccountId = value);
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Please select an account';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Transaction reference
                    TextFormField(
                      controller: _referenceController,
                      decoration: const InputDecoration(
                        labelText: 'Transaction Reference (Optional)',
                        hintText: 'UPI ID, Check number, etc.',
                        prefixIcon: Icon(Icons.receipt_long_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Notes
                    TextFormField(
                      controller: _notesController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Notes (Optional)',
                        prefixIcon: Icon(Icons.note_outlined),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Submit button
                    LoadingButton(
                      onPressed: _submit,
                      isLoading:
                          state is BookingDetailLoaded && state.isProcessing,
                      label: 'Record Payment',
                      icon: Icons.check,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
