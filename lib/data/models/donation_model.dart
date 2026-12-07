import 'package:equatable/equatable.dart';

class DonationModel extends Equatable {
  final int id;
  final String donationNumber;
  final String donorName;
  final String? donorPhone;
  final String? donorEmail;
  final String? donorAddress;
  final int donationHeadId;
  final String? donationHeadName;
  final double amount;
  final String? amountFormatted;
  final String donationType; // financial, asset
  final String? paymentMethod;
  final String? paymentMethodLabel;
  final String? referenceNumber;
  final int? assetTypeId;
  final String? assetTypeName;
  final String? assetDescription;
  final String donationDate;
  final String? donationDateFormatted;
  final String? notes;
  final int? receivedById;
  final String? receivedByName;
  final DateTime? createdAt;

  const DonationModel({
    required this.id,
    required this.donationNumber,
    required this.donorName,
    this.donorPhone,
    this.donorEmail,
    this.donorAddress,
    required this.donationHeadId,
    this.donationHeadName,
    required this.amount,
    this.amountFormatted,
    this.donationType = 'financial',
    this.paymentMethod,
    this.paymentMethodLabel,
    this.referenceNumber,
    this.assetTypeId,
    this.assetTypeName,
    this.assetDescription,
    required this.donationDate,
    this.donationDateFormatted,
    this.notes,
    this.receivedById,
    this.receivedByName,
    this.createdAt,
  });

  factory DonationModel.fromJson(Map<String, dynamic> json) {
    return DonationModel(
      id: json['id'] as int,
      donationNumber: json['donation_number'] as String,
      donorName: json['donor_name'] as String,
      donorPhone: json['donor_phone'] as String?,
      donorEmail: json['donor_email'] as String?,
      donorAddress: json['donor_address'] as String?,
      donationHeadId: json['donation_head_id'] as int,
      donationHeadName: json['donation_head']?['name'] as String? ??
          json['donation_head_name'] as String?,
      amount: (json['amount'] as num).toDouble(),
      amountFormatted: json['amount_formatted'] as String?,
      donationType: json['donation_type'] as String? ?? 'financial',
      paymentMethod: json['payment_method'] as String?,
      paymentMethodLabel: json['payment_method_label'] as String?,
      referenceNumber: json['reference_number'] as String?,
      assetTypeId: json['asset_type_id'] as int?,
      assetTypeName: json['asset_type']?['name'] as String?,
      assetDescription: json['asset_description'] as String?,
      donationDate: json['donation_date'] as String,
      donationDateFormatted: json['donation_date_formatted'] as String?,
      notes: json['notes'] as String?,
      receivedById: json['received_by']?['id'] as int?,
      receivedByName: json['received_by']?['name'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  bool get isAssetDonation => donationType == 'asset';

  @override
  List<Object?> get props => [id, donationNumber, donorName, amount];
}

class DonationHeadModel extends Equatable {
  final int id;
  final String name;
  final String? description;
  final bool isActive;

  const DonationHeadModel({
    required this.id,
    required this.name,
    this.description,
    this.isActive = true,
  });

  factory DonationHeadModel.fromJson(Map<String, dynamic> json) {
    return DonationHeadModel(
      id: json['id'] as int,
      name: json['name'] as String,
      description: json['description'] as String?,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props => [id, name];
}

class AssetTypeModel extends Equatable {
  final int id;
  final String name;
  final String? description;

  const AssetTypeModel({
    required this.id,
    required this.name,
    this.description,
  });

  factory AssetTypeModel.fromJson(Map<String, dynamic> json) {
    return AssetTypeModel(
      id: json['id'] as int,
      name: json['name'] as String,
      description: json['description'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, name];
}

class CreateDonationRequest {
  final String donorName;
  final String? donorPhone;
  final String? donorEmail;
  final String? donorAddress;
  final int donationHeadId;
  final double amount;
  final String donationType;
  final String? paymentMethod;
  final String? referenceNumber;
  final int? assetTypeId;
  final String? assetDescription;
  final String donationDate;
  final String? notes;

  CreateDonationRequest({
    required this.donorName,
    this.donorPhone,
    this.donorEmail,
    this.donorAddress,
    required this.donationHeadId,
    required this.amount,
    this.donationType = 'financial',
    this.paymentMethod,
    this.referenceNumber,
    this.assetTypeId,
    this.assetDescription,
    required this.donationDate,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'donor_name': donorName,
      if (donorPhone != null) 'donor_phone': donorPhone,
      if (donorEmail != null) 'donor_email': donorEmail,
      if (donorAddress != null) 'donor_address': donorAddress,
      'donation_head_id': donationHeadId,
      'amount': amount,
      'donation_type': donationType,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (referenceNumber != null) 'reference_number': referenceNumber,
      if (assetTypeId != null) 'asset_type_id': assetTypeId,
      if (assetDescription != null) 'asset_description': assetDescription,
      'donation_date': donationDate,
      if (notes != null) 'notes': notes,
    };
  }
}
