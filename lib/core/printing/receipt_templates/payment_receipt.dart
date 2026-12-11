import 'package:intl/intl.dart';

import '../../../data/models/booking_model.dart';
import '../esc_pos_generator.dart';

/// Generates payment receipt for thermal printer
class PaymentReceipt {
  final BookingModel booking;
  final BookingPaymentModel payment;
  final String templeName;
  final String? templeAddress;
  final String? templePhone;

  PaymentReceipt({
    required this.booking,
    required this.payment,
    required this.templeName,
    this.templeAddress,
    this.templePhone,
  });

  List<int> generate() {
    final gen = EscPosGenerator(paperWidth: 48);
    final dateFormat = DateFormat('dd-MM-yyyy hh:mm a');

    gen.initialize();

    // Header
    gen.header(templeName);
    if (templeAddress != null) {
      gen.align(TextAlign.center).textLn(templeAddress!);
    }
    if (templePhone != null) {
      gen.align(TextAlign.center).textLn('Ph: $templePhone');
    }
    gen.align(TextAlign.left);
    gen.hr(char: '=');

    // Receipt title
    gen.subheader('PAYMENT RECEIPT');
    gen.hr();

    // Payment details
    gen.keyValue('Receipt No', 'PAY-${payment.id}');
    gen.keyValue('Date', payment.paymentDateFormatted ?? payment.paymentDate);
    gen.keyValue('Booking No', booking.bookingNumber);
    gen.hr();

    // Customer details
    gen.keyValue('Name', booking.displayContactName);
    gen.keyValue('Phone', booking.contactNumber ?? '-');
    gen.hr();

    // Payment info
    gen.fontSize(FontSize.doubleHeight);
    gen.amount('Amount Received', 'Rs.${payment.amount.toStringAsFixed(2)}');
    gen.fontSize(FontSize.normal);
    gen.emptyLine();

    gen.keyValue('Payment Mode', payment.paymentMethodLabel ?? payment.paymentMethod);
    if (payment.referenceNumber != null && payment.referenceNumber!.isNotEmpty) {
      gen.keyValue('Reference', payment.referenceNumber!);
    }
    gen.hr();

    // Booking summary
    gen.textLn('Booking Summary:');
    gen.row('Total Amount', 'Rs.${booking.totalAmount.toStringAsFixed(2)}');
    gen.row('Total Paid', 'Rs.${booking.paidAmount.toStringAsFixed(2)}');

    if (booking.balanceAmount > 0) {
      gen.bold(true);
      gen.row('Balance Due', 'Rs.${booking.balanceAmount.toStringAsFixed(2)}');
      gen.bold(false);
    } else {
      gen.bold(true);
      gen.align(TextAlign.center).textLn('** FULLY PAID **');
      gen.bold(false);
      gen.align(TextAlign.left);
    }

    gen.hr();

    // Footer
    gen.align(TextAlign.center);
    gen.emptyLine();
    gen.textLn('Thank you!');
    gen.emptyLine();
    gen.textLn(dateFormat.format(DateTime.now()));
    if (payment.receivedByName != null) {
      gen.textLn('Received by: ${payment.receivedByName}');
    }
    gen.align(TextAlign.left);

    gen.emptyLine(3);
    gen.partialCut();

    return gen.build();
  }
}
