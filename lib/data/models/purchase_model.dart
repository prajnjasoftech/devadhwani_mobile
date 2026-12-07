import 'package:equatable/equatable.dart';

class PurchaseModel extends Equatable {
  final int id;
  final String purchaseNumber;
  final DateTime purchaseDate;
  final int vendorId;
  final String? vendorName;
  final int categoryId;
  final String? categoryName;
  final int? purposeId;
  final String? purposeName;
  final String itemDescription;
  final double quantity;
  final String? unit;
  final double unitPrice;
  final double totalAmount;
  final String paymentStatus;
  final double paidAmount;
  final String? invoiceNumber;
  final String? notes;
  final DateTime createdAt;

  const PurchaseModel({
    required this.id,
    required this.purchaseNumber,
    required this.purchaseDate,
    required this.vendorId,
    this.vendorName,
    required this.categoryId,
    this.categoryName,
    this.purposeId,
    this.purposeName,
    required this.itemDescription,
    required this.quantity,
    this.unit,
    required this.unitPrice,
    required this.totalAmount,
    required this.paymentStatus,
    required this.paidAmount,
    this.invoiceNumber,
    this.notes,
    required this.createdAt,
  });

  double get balanceAmount => totalAmount - paidAmount;

  bool get isPaid => paymentStatus == 'paid';

  factory PurchaseModel.fromJson(Map<String, dynamic> json) {
    return PurchaseModel(
      id: json['id'] as int,
      purchaseNumber: json['purchase_number'] as String,
      purchaseDate: DateTime.parse(json['purchase_date'] as String),
      vendorId: json['vendor_id'] as int,
      vendorName: json['vendor']?['name'] as String? ?? json['vendor_name'] as String?,
      categoryId: json['category_id'] as int,
      categoryName: json['category']?['name'] as String? ?? json['category_name'] as String?,
      purposeId: json['purpose_id'] as int?,
      purposeName: json['purpose']?['name'] as String? ?? json['purpose_name'] as String?,
      itemDescription: json['item_description'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      unit: json['unit'] as String?,
      unitPrice: (json['unit_price'] as num).toDouble(),
      totalAmount: (json['total_amount'] as num).toDouble(),
      paymentStatus: json['payment_status'] as String,
      paidAmount: (json['paid_amount'] as num?)?.toDouble() ?? 0.0,
      invoiceNumber: json['invoice_number'] as String?,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  @override
  List<Object?> get props => [
        id,
        purchaseNumber,
        purchaseDate,
        vendorId,
        vendorName,
        categoryId,
        categoryName,
        purposeId,
        purposeName,
        itemDescription,
        quantity,
        unit,
        unitPrice,
        totalAmount,
        paymentStatus,
        paidAmount,
        invoiceNumber,
        notes,
        createdAt,
      ];
}

class VendorModel extends Equatable {
  final int id;
  final String name;
  final String? contactPerson;
  final String? phone;
  final String? address;

  const VendorModel({
    required this.id,
    required this.name,
    this.contactPerson,
    this.phone,
    this.address,
  });

  factory VendorModel.fromJson(Map<String, dynamic> json) {
    return VendorModel(
      id: json['id'] as int,
      name: json['name'] as String,
      contactPerson: json['contact_person'] as String?,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, name, contactPerson, phone, address];
}

class PurchaseCategoryModel extends Equatable {
  final int id;
  final String name;
  final String? description;

  const PurchaseCategoryModel({
    required this.id,
    required this.name,
    this.description,
  });

  factory PurchaseCategoryModel.fromJson(Map<String, dynamic> json) {
    return PurchaseCategoryModel(
      id: json['id'] as int,
      name: json['name'] as String,
      description: json['description'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, name, description];
}

class PurchasePurposeModel extends Equatable {
  final int id;
  final String name;
  final String? description;

  const PurchasePurposeModel({
    required this.id,
    required this.name,
    this.description,
  });

  factory PurchasePurposeModel.fromJson(Map<String, dynamic> json) {
    return PurchasePurposeModel(
      id: json['id'] as int,
      name: json['name'] as String,
      description: json['description'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, name, description];
}

class CreatePurchaseRequest {
  final DateTime purchaseDate;
  final int vendorId;
  final int categoryId;
  final int? purposeId;
  final String itemDescription;
  final double quantity;
  final String? unit;
  final double unitPrice;
  final String? invoiceNumber;
  final String? notes;

  const CreatePurchaseRequest({
    required this.purchaseDate,
    required this.vendorId,
    required this.categoryId,
    this.purposeId,
    required this.itemDescription,
    required this.quantity,
    this.unit,
    required this.unitPrice,
    this.invoiceNumber,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'purchase_date': purchaseDate.toIso8601String().split('T')[0],
      'vendor_id': vendorId,
      'category_id': categoryId,
      if (purposeId != null) 'purpose_id': purposeId,
      'item_description': itemDescription,
      'quantity': quantity,
      if (unit != null) 'unit': unit,
      'unit_price': unitPrice,
      if (invoiceNumber != null) 'invoice_number': invoiceNumber,
      if (notes != null) 'notes': notes,
    };
  }
}
