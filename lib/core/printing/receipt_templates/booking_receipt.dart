import 'package:intl/intl.dart';

import '../../../data/models/booking_model.dart';
import '../../utils/nakshatra_names.dart';
import '../../../shared/enums/payment_status.dart';
import '../esc_pos_generator.dart';

/// Generates booking receipt for thermal printer
class BookingReceipt {
  final BookingModel booking;
  final String templeName;
  final String? templeAddress;
  final String? templePhone;

  BookingReceipt({
    required this.booking,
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
    gen.subheader('BOOKING RECEIPT');
    gen.hr();

    // Booking details
    gen.keyValue('Booking No', booking.bookingNumber);
    gen.keyValue('Date', booking.bookingDateFormatted ?? booking.bookingDate ?? '');
    gen.keyValue('Name', booking.displayContactName);
    gen.keyValue('Phone', booking.contactNumber ?? '-');
    gen.hr();

    // Items
    gen.bold(true).textLn('POOJA DETAILS').bold(false);
    gen.emptyLine();

    for (final item in booking.items) {
      // Pooja name
      gen.bold(true).textLn(item.poojaName ?? 'Pooja').bold(false);

      if (item.deityName != null) {
        gen.textLn('  Deity: ${item.deityName}');
      }

      gen.textLn('  Date: ${item.startDateFormatted ?? item.startDate}');

      if (item.frequency != 'once') {
        gen.textLn('  Frequency: ${item.frequencyLabel ?? item.frequency}');
        if (item.endDateFormatted != null) {
          gen.textLn('  End: ${item.endDateFormatted}');
        }
      }

      // Beneficiaries
      if (item.beneficiaries.isNotEmpty) {
        gen.textLn('  Devotees:');
        for (final ben in item.beneficiaries) {
          String devoteeInfo = '    - ${ben.name}';
          // English and Malayalam, so the line stays readable even on a
          // printer that can't print Malayalam.
          final ml = ben.nakshathraNameMalayalam ??
              malayalamScriptNakshatra(ben.nakshathraName);
          if (ben.nakshathraName != null) {
            devoteeInfo += ml != null
                ? ' (${ben.nakshathraName} / $ml)'
                : ' (${ben.nakshathraName})';
          }
          gen.textLn(devoteeInfo);
        }
      }

      // Item amount
      gen.row(
        '  ${item.beneficiaryCount} x ${item.occurrenceCount} x Rs.${item.unitAmount.toStringAsFixed(0)}',
        'Rs.${item.totalAmount.toStringAsFixed(2)}',
      );
      gen.emptyLine();
    }

    gen.hr();

    // Totals
    gen.amount('Total Amount', 'Rs.${booking.totalAmount.toStringAsFixed(2)}');
    gen.amount('Paid Amount', 'Rs.${booking.paidAmount.toStringAsFixed(2)}');

    if (booking.balanceAmount > 0) {
      gen.amount('Balance Due', 'Rs.${booking.balanceAmount.toStringAsFixed(2)}');
    }

    gen.hr();

    // Payment status
    gen.align(TextAlign.center);
    if (booking.paymentStatus == PaymentStatus.paid) {
      gen.bold(true).textLn('** PAID IN FULL **').bold(false);
    } else if (booking.paymentStatus == PaymentStatus.partiallyPaid) {
      gen.textLn('PARTIALLY PAID');
    } else {
      gen.textLn('PAYMENT PENDING');
    }

    // Footer
    gen.emptyLine();
    gen.textLn('Thank you for your booking!');
    gen.textLn('May God bless you.');
    gen.emptyLine();
    gen.textLn(dateFormat.format(DateTime.now()));
    gen.align(TextAlign.left);

    gen.emptyLine(3);
    gen.partialCut();

    return gen.build();
  }
}
