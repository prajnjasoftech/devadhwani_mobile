import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/printing/printing.dart';
import '../../../data/models/booking_model.dart';
import '../../bloc/auth/auth_bloc.dart';

/// Prints booking and payment receipts on the connected thermal printer.
///
/// With [auto] set (used right after a booking or payment is saved, like the
/// web UI's automatic print) nothing is shown when no printer is connected;
/// otherwise the user is told and offered the printer settings.
class ReceiptPrinter {
  ReceiptPrinter._();

  static Future<bool> printBooking(
    BuildContext context,
    BookingModel booking, {
    bool auto = false,
  }) {
    final t = _temple(context);
    return _print(
      context,
      () => BookingReceipt(
        booking: booking,
        templeName: t.name,
        templeAddress: t.address,
        templePhone: t.phone,
      ).generate(),
      auto: auto,
      successMessage: 'Booking receipt printed',
    );
  }

  static Future<bool> printPayment(
    BuildContext context,
    BookingModel booking,
    BookingPaymentModel payment, {
    bool auto = false,
  }) {
    final t = _temple(context);
    return _print(
      context,
      () => PaymentReceipt(
        booking: booking,
        payment: payment,
        templeName: t.name,
        templeAddress: t.address,
        templePhone: t.phone,
      ).generate(),
      auto: auto,
      successMessage: 'Payment receipt printed',
    );
  }

  static ({String name, String? address, String? phone}) _temple(
      BuildContext context) {
    final temple = context.read<AuthBloc>().currentUser?.temple;
    return (
      name: temple?.name ?? 'Temple',
      address: temple?.address,
      phone: temple?.phone,
    );
  }

  static Future<bool> _print(
    BuildContext context,
    List<int> Function() generate, {
    required bool auto,
    required String successMessage,
  }) async {
    final printerService = GetIt.instance<PrinterService>();
    final messenger = ScaffoldMessenger.of(context);

    if (!printerService.isConnected) {
      if (!auto) {
        messenger.showSnackBar(
          SnackBar(
            content:
                const Text('Printer not connected. Go to Settings to connect.'),
            backgroundColor: AppColors.warning,
            action: SnackBarAction(
              label: 'Settings',
              onPressed: () => context.push('/settings/printer'),
            ),
          ),
        );
      }
      return false;
    }

    final success = await printerService.printBytes(generate());
    messenger.showSnackBar(
      SnackBar(
        content: Text(success
            ? successMessage
            : 'Failed to print. Check printer connection.'),
        backgroundColor: success ? AppColors.success : AppColors.error,
      ),
    );
    return success;
  }
}
