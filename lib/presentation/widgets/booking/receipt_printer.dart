import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/printing/printing.dart';
import '../../../data/models/booking_model.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../common/printer_alert.dart';
import 'receipt_pdf.dart';

/// Prints booking and payment receipts on the connected thermal printer,
/// or as a PDF.
///
/// When the printer is not connected, or printing fails, a large
/// [PrinterAlert] banner says so (also for the automatic print right after
/// a booking or payment is saved) and offers the receipt as a PDF instead.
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
      receipt: 'The receipt for booking ${booking.bookingNumber}',
      onSavePdf: (ctx) => saveBookingPdf(ctx, booking),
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
      receipt: 'The payment receipt PAY-${payment.id}',
      onSavePdf: (ctx) => savePaymentPdf(ctx, booking, payment),
      successMessage: 'Payment receipt printed',
    );
  }

  /// Shows the booking receipt as a PDF to print, save or share.
  static Future<void> saveBookingPdf(
          BuildContext context, BookingModel booking) =>
      ReceiptPdf.showBooking(context, booking, _temple(context));

  /// Shows the payment receipt as a PDF to print, save or share.
  static Future<void> savePaymentPdf(
    BuildContext context,
    BookingModel booking,
    BookingPaymentModel payment,
  ) =>
      ReceiptPdf.showPayment(context, booking, payment, _temple(context));

  static ReceiptTemple _temple(BuildContext context) {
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
    required String receipt,
    required void Function(BuildContext) onSavePdf,
    required String successMessage,
  }) async {
    final printerService = GetIt.instance<PrinterService>();
    final messenger = ScaffoldMessenger.of(context);

    if (!printerService.isConnected) {
      PrinterAlert.notConnected(receipt: receipt, onSavePdf: onSavePdf);
      return false;
    }

    final success = await printerService.printBytes(generate());
    if (success) {
      PrinterAlert.clear();
      messenger.showSnackBar(
        SnackBar(
          content: Text(successMessage),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      PrinterAlert.printFailed(receipt: receipt, onSavePdf: onSavePdf);
    }
    return success;
  }
}
