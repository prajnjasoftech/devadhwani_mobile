import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../config/theme/app_theme.dart';
import '../../../data/models/booking_model.dart';
import '../../../shared/enums/payment_status.dart';

/// Temple details printed at the top of a receipt.
typedef ReceiptTemple = ({String name, String? address, String? phone});

/// Booking and payment receipts as PDF, for printing on any printer or
/// saving and sharing when the thermal printer is not available.
///
/// The receipt is drawn by Flutter and placed in the PDF as an image, so
/// Malayalam (nakshatra names) is shaped correctly; the PDF library cannot
/// lay out Malayalam text itself.
class ReceiptPdf {
  ReceiptPdf._();

  static Future<void> showBooking(
    BuildContext context,
    BookingModel booking,
    ReceiptTemple temple,
  ) {
    return _showPreview(
      context,
      fileName: 'Booking-${booking.bookingNumber}',
      receipt: _BookingReceiptView(booking: booking, temple: temple),
    );
  }

  static Future<void> showPayment(
    BuildContext context,
    BookingModel booking,
    BookingPaymentModel payment,
    ReceiptTemple temple,
  ) {
    return _showPreview(
      context,
      fileName: 'Payment-PAY-${payment.id}',
      receipt: _PaymentReceiptView(
        booking: booking,
        payment: payment,
        temple: temple,
      ),
    );
  }

  static Future<void> _showPreview(
    BuildContext context, {
    required String fileName,
    required Widget receipt,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) =>
          _ReceiptPreviewDialog(fileName: fileName, receipt: receipt),
    );
  }
}

class _ReceiptPreviewDialog extends StatefulWidget {
  final String fileName;
  final Widget receipt;

  const _ReceiptPreviewDialog({required this.fileName, required this.receipt});

  @override
  State<_ReceiptPreviewDialog> createState() => _ReceiptPreviewDialogState();
}

class _ReceiptPreviewDialogState extends State<_ReceiptPreviewDialog> {
  final _receiptKey = GlobalKey();
  bool _busy = false;

  /// Renders the receipt shown in the dialog into a one-page PDF the width
  /// of an 80mm receipt roll.
  Future<Uint8List> _buildPdf() async {
    final boundary = _receiptKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();

    const margin = 4 * PdfPageFormat.mm;
    const width = 80 * PdfPageFormat.mm;
    final height =
        (width - 2 * margin) * image.height / image.width + 2 * margin;

    final doc = pw.Document(title: widget.fileName, creator: 'Devadhwani');
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat(width, height, marginAll: margin),
      build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.contain),
    ));
    return doc.save();
  }

  Future<void> _run(Future<void> Function(Uint8List pdf) action) async {
    setState(() => _busy = true);
    try {
      await action(await _buildPdf());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not make the PDF: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
              child: Row(
                children: [
                  const Icon(Icons.picture_as_pdf_outlined,
                      color: AppColors.primary),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Receipt PDF', style: AppTextStyles.headline3),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),
            Flexible(
              child: Container(
                color: AppColors.surfaceVariant,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: RepaintBoundary(
                        key: _receiptKey,
                        child: widget.receipt,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _run((pdf) => Printing.sharePdf(
                                bytes: pdf,
                                filename: '${widget.fileName}.pdf',
                              )),
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: const Text('Share'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _run((pdf) => Printing.layoutPdf(
                                name: widget.fileName,
                                onLayout: (_) async => pdf,
                              )),
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.print_outlined, size: 18),
                      label: const Text('Print / Save PDF'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Receipt layouts (the same content as the thermal receipts)
// ---------------------------------------------------------------------------

const _ink = Color(0xFF111111);
const _muted = Color(0xFF555555);
final _money = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
final _printedAt = DateFormat('dd-MM-yyyy hh:mm a');

class _ReceiptPaper extends StatelessWidget {
  final ReceiptTemple temple;
  final String title;
  final List<Widget> children;

  const _ReceiptPaper({
    required this.temple,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 320,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: _ink, fontSize: 12.5, height: 1.35),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              temple.name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            if (temple.address != null && temple.address!.isNotEmpty)
              Text(temple.address!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _muted)),
            if (temple.phone != null && temple.phone!.isNotEmpty)
              Text('Ph: ${temple.phone}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _muted)),
            const _Rule(double: true),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const _Rule(),
            ...children,
            const SizedBox(height: 14),
            Text(
              'Printed ${_printedAt.format(DateTime.now())}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  final bool double;

  const _Rule({this.double = false});

  @override
  Widget build(BuildContext context) {
    final line = Container(height: 1, color: _ink.withValues(alpha: 0.6));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: double
          ? Column(children: [line, const SizedBox(height: 2), line])
          : line,
    );
  }
}

class _KeyValue extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final double fontSize;

  const _KeyValue(this.label, this.value,
      {this.bold = false, this.fontSize = 12.5});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: fontSize,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: style.copyWith(color: _muted)),
          ),
          Expanded(
            child: Text(value, textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  final String text;

  const _Stamp(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1),
      ),
    );
  }
}

class _BookingReceiptView extends StatelessWidget {
  final BookingModel booking;
  final ReceiptTemple temple;

  const _BookingReceiptView({required this.booking, required this.temple});

  @override
  Widget build(BuildContext context) {
    return _ReceiptPaper(
      temple: temple,
      title: 'BOOKING RECEIPT',
      children: [
        _KeyValue('Booking No', booking.bookingNumber, bold: true),
        _KeyValue(
            'Date', booking.bookingDateFormatted ?? booking.bookingDate ?? ''),
        _KeyValue('Name', booking.displayContactName),
        _KeyValue('Phone', booking.contactNumber ?? '-'),
        const _Rule(),
        const Text('POOJA DETAILS',
            style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.6)),
        const SizedBox(height: 6),
        for (final item in booking.items) ...[
          Text(item.poojaName ?? 'Pooja',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          if (item.deityName != null) Text('Deity: ${item.deityName}'),
          Text('Date: ${item.startDateFormatted ?? item.startDate}'),
          if (item.frequency != 'once') ...[
            Text('Frequency: ${item.frequencyLabel ?? item.frequency}'),
            if (item.endDateFormatted != null)
              Text('End: ${item.endDateFormatted}'),
          ],
          if (item.beneficiaries.isNotEmpty) ...[
            const Text('Devotees:'),
            for (final ben in item.beneficiaries)
              Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Text(
                  '• ${ben.name}'
                  '${_star(ben) != null ? ' – ${_star(ben)}' : ''}',
                ),
              ),
          ],
          _KeyValue(
            '${item.beneficiaryCount} × ${item.occurrenceCount} × '
            '${_money.format(item.unitAmount)}',
            _money.format(item.totalAmount),
          ),
          const SizedBox(height: 8),
        ],
        const _Rule(),
        _KeyValue('Total Amount', _money.format(booking.totalAmount),
            bold: true, fontSize: 13.5),
        _KeyValue('Paid Amount', _money.format(booking.paidAmount)),
        if (booking.balanceAmount > 0)
          _KeyValue('Balance Due', _money.format(booking.balanceAmount),
              bold: true),
        const _Rule(),
        _Stamp(switch (booking.paymentStatus) {
          PaymentStatus.paid => '** PAID IN FULL **',
          PaymentStatus.partiallyPaid => 'PARTIALLY PAID',
          _ => 'PAYMENT PENDING',
        }),
        const SizedBox(height: 10),
        const Text('Thank you for your booking!\nMay God bless you.',
            textAlign: TextAlign.center),
      ],
    );
  }

  /// The nakshatra in Malayalam script when known.
  static String? _star(BookingBeneficiaryModel ben) {
    final ml = ben.nakshathraNameMalayalam;
    if (ml != null && ml.trim().isNotEmpty) return ml;
    return ben.nakshathraName;
  }
}

class _PaymentReceiptView extends StatelessWidget {
  final BookingModel booking;
  final BookingPaymentModel payment;
  final ReceiptTemple temple;

  const _PaymentReceiptView({
    required this.booking,
    required this.payment,
    required this.temple,
  });

  @override
  Widget build(BuildContext context) {
    final reference = payment.referenceNumber;
    return _ReceiptPaper(
      temple: temple,
      title: 'PAYMENT RECEIPT',
      children: [
        _KeyValue('Receipt No', 'PAY-${payment.id}', bold: true),
        _KeyValue('Date', payment.paymentDateFormatted ?? payment.paymentDate),
        _KeyValue('Booking No', booking.bookingNumber),
        const _Rule(),
        _KeyValue('Name', booking.displayContactName),
        _KeyValue('Phone', booking.contactNumber ?? '-'),
        const _Rule(),
        _KeyValue('Amount Received', _money.format(payment.amount),
            bold: true, fontSize: 15),
        _KeyValue('Payment Mode',
            payment.paymentMethodLabel ?? payment.paymentMethod),
        if (reference != null && reference.isNotEmpty)
          _KeyValue('Reference', reference),
        const _Rule(),
        const Text('Booking Summary',
            style: TextStyle(fontWeight: FontWeight.w700)),
        _KeyValue('Total Amount', _money.format(booking.totalAmount)),
        _KeyValue('Total Paid', _money.format(booking.paidAmount)),
        if (booking.balanceAmount > 0)
          _KeyValue('Balance Due', _money.format(booking.balanceAmount),
              bold: true)
        else
          const _Stamp('** FULLY PAID **'),
        const _Rule(),
        const Text('Thank you!', textAlign: TextAlign.center),
        if (payment.receivedByName != null)
          Text('Received by: ${payment.receivedByName}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted)),
      ],
    );
  }
}
