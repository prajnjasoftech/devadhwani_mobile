import 'package:intl/intl.dart';

import '../esc_pos_generator.dart';

/// Donation data for receipt generation
class DonationReceiptData {
  final String donationNumber;
  final String donorName;
  final String? donorPhone;
  final String? donorAddress;
  final String donationHead;
  final double amount;
  final String paymentMethod;
  final String? referenceNumber;
  final String donationDate;
  final String? receivedByName;
  final String? notes;
  final bool isAssetDonation;
  final String? assetType;
  final String? assetDescription;

  DonationReceiptData({
    required this.donationNumber,
    required this.donorName,
    this.donorPhone,
    this.donorAddress,
    required this.donationHead,
    required this.amount,
    required this.paymentMethod,
    this.referenceNumber,
    required this.donationDate,
    this.receivedByName,
    this.notes,
    this.isAssetDonation = false,
    this.assetType,
    this.assetDescription,
  });
}

/// Generates donation receipt for thermal printer
class DonationReceipt {
  final DonationReceiptData donation;
  final String templeName;
  final String? templeAddress;
  final String? templePhone;

  DonationReceipt({
    required this.donation,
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
    gen.subheader('DONATION RECEIPT');
    gen.hr();

    // Donation details
    gen.keyValue('Receipt No', donation.donationNumber);
    gen.keyValue('Date', donation.donationDate);
    gen.hr();

    // Donor details
    gen.bold(true).textLn('DONOR DETAILS').bold(false);
    gen.keyValue('Name', donation.donorName);
    if (donation.donorPhone != null) {
      gen.keyValue('Phone', donation.donorPhone!);
    }
    if (donation.donorAddress != null && donation.donorAddress!.isNotEmpty) {
      gen.textLn('Address:');
      gen.textLn('  ${donation.donorAddress}');
    }
    gen.hr();

    // Donation details
    gen.bold(true).textLn('DONATION DETAILS').bold(false);
    gen.keyValue('Purpose', donation.donationHead);

    if (donation.isAssetDonation) {
      gen.keyValue('Type', 'Asset Donation');
      if (donation.assetType != null) {
        gen.keyValue('Asset Type', donation.assetType!);
      }
      if (donation.assetDescription != null) {
        gen.textLn('Description:');
        gen.textLn('  ${donation.assetDescription}');
      }
      gen.keyValue('Est. Value', 'Rs.${donation.amount.toStringAsFixed(2)}');
    } else {
      gen.keyValue('Payment Mode', donation.paymentMethod);
      if (donation.referenceNumber != null && donation.referenceNumber!.isNotEmpty) {
        gen.keyValue('Reference', donation.referenceNumber!);
      }
    }

    gen.hr();

    // Amount
    if (!donation.isAssetDonation) {
      gen.fontSize(FontSize.doubleHeight);
      gen.amount('Amount', 'Rs.${donation.amount.toStringAsFixed(2)}');
      gen.fontSize(FontSize.normal);
    }

    gen.hr();

    // Notes
    if (donation.notes != null && donation.notes!.isNotEmpty) {
      gen.textLn('Notes: ${donation.notes}');
      gen.hr();
    }

    // Footer
    gen.align(TextAlign.center);
    gen.emptyLine();
    gen.bold(true).textLn('** THANK YOU FOR YOUR DONATION **').bold(false);
    gen.emptyLine();
    gen.textLn('May God bless you abundantly!');
    gen.emptyLine();
    gen.textLn(dateFormat.format(DateTime.now()));
    if (donation.receivedByName != null) {
      gen.textLn('Received by: ${donation.receivedByName}');
    }
    gen.align(TextAlign.left);

    gen.emptyLine(3);
    gen.partialCut();

    return gen.build();
  }
}
