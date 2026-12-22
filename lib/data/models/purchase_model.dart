import 'package:equatable/equatable.dart';

import 'spend_shared.dart';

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

  /// `pending`, `partial` or `paid`.
  final String paymentStatus;
  final double paidAmount;
  final String? paymentMethod;
  final int? accountId;
  final String? accountName;
  final String? billNumber;
  final String? notes;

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
    this.paymentMethod,
    this.accountId,
    this.accountName,
    this.billNumber,
    this.notes,
  });

  double get balanceAmount {
    final balance = totalAmount - paidAmount;
    return balance > 0 ? balance : 0;
  }

  bool get isPaid => paymentStatus == 'paid';

  factory PurchaseModel.fromJson(Map<String, dynamic> json) {
    final vendor = json['vendor'] as Map<String, dynamic>?;
    final category = json['category'] as Map<String, dynamic>?;
    final purpose = json['purpose'] as Map<String, dynamic>?;
    final account = json['account'] as Map<String, dynamic>?;
    return PurchaseModel(
      id: toIntValue(json['id']),
      purchaseNumber: json['purchase_number']?.toString() ?? '',
      purchaseDate: parseDateOnly(json['purchase_date']),
      vendorId: toIntValue(json['vendor_id']),
      vendorName: toNullableString(vendor?['name']),
      categoryId: toIntValue(json['category_id']),
      categoryName: toNullableString(category?['name']),
      purposeId: toNullableInt(json['purpose_id']),
      purposeName: toNullableString(purpose?['name']),
      itemDescription: json['item_description']?.toString() ?? '',
      quantity: toDoubleValue(json['quantity']),
      unit: toNullableString(json['unit']),
      unitPrice: toDoubleValue(json['unit_price']),
      totalAmount: toDoubleValue(json['total_amount']),
      paymentStatus: json['payment_status']?.toString() ?? 'pending',
      paidAmount: toDoubleValue(json['paid_amount']),
      paymentMethod: toNullableString(json['payment_method']),
      accountId: toNullableInt(json['account_id']),
      accountName: toNullableString(account?['account_name']),
      billNumber: toNullableString(json['bill_number']),
      notes: toNullableString(json['notes']),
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
        paymentMethod,
        accountId,
        accountName,
        billNumber,
        notes,
      ];
}

class VendorModel extends Equatable {
  final int id;
  final String name;
  final String? description;
  final String? contactPerson;
  final String? contactNumber;
  final String? email;
  final String? address;
  final String? gstNumber;
  final String? notes;
  final bool isActive;
  final int purchasesCount;

  const VendorModel({
    required this.id,
    required this.name,
    this.description,
    this.contactPerson,
    this.contactNumber,
    this.email,
    this.address,
    this.gstNumber,
    this.notes,
    this.isActive = true,
    this.purchasesCount = 0,
  });

  factory VendorModel.fromJson(Map<String, dynamic> json) {
    return VendorModel(
      id: toIntValue(json['id']),
      name: json['name']?.toString() ?? '',
      description: toNullableString(json['description']),
      contactPerson: toNullableString(json['contact_person']),
      contactNumber: toNullableString(json['contact_number']),
      email: toNullableString(json['email']),
      address: toNullableString(json['address']),
      gstNumber: toNullableString(json['gst_number']),
      notes: toNullableString(json['notes']),
      isActive: toBoolValue(json['is_active'], fallback: true),
      purchasesCount: toIntValue(json['purchases_count']),
    );
  }

  VendorModel copyWith({bool? isActive}) => VendorModel(
        id: id,
        name: name,
        description: description,
        contactPerson: contactPerson,
        contactNumber: contactNumber,
        email: email,
        address: address,
        gstNumber: gstNumber,
        notes: notes,
        isActive: isActive ?? this.isActive,
        purchasesCount: purchasesCount,
      );

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        contactPerson,
        contactNumber,
        email,
        address,
        gstNumber,
        notes,
        isActive,
        purchasesCount,
      ];
}

/// Body of `POST /purchases` and `PUT /purchases/{id}`.
class PurchaseRequest {
  final DateTime purchaseDate;
  final int vendorId;
  final int categoryId;
  final int purposeId;
  final String itemDescription;
  final double quantity;
  final String? unit;
  final double unitPrice;
  final String? billNumber;
  final String? notes;

  /// Payment fields are sent only when creating. On edit the payment
  /// stays as recorded; further payments go through "Add Payment", which
  /// also writes the ledger entry.
  final double? paidAmount;
  final String? paymentMethod;
  final int? accountId;

  /// Recomputed from the paid amount and the (possibly new) total.
  final String paymentStatus;

  const PurchaseRequest({
    required this.purchaseDate,
    required this.vendorId,
    required this.categoryId,
    required this.purposeId,
    required this.itemDescription,
    required this.quantity,
    this.unit,
    required this.unitPrice,
    this.billNumber,
    this.notes,
    this.paidAmount,
    this.paymentMethod,
    this.accountId,
    required this.paymentStatus,
  });

  Map<String, dynamic> toJson() => {
        'purchase_date': apiDateString(purchaseDate),
        'vendor_id': vendorId,
        'category_id': categoryId,
        'purpose_id': purposeId,
        'item_description': itemDescription,
        'quantity': quantity,
        'unit': unit,
        'unit_price': unitPrice,
        'bill_number': billNumber,
        'notes': notes,
        'payment_status': paymentStatus,
        if (paidAmount != null) 'paid_amount': paidAmount,
        if (paymentMethod != null) 'payment_method': paymentMethod,
        if (accountId != null) 'account_id': accountId,
      };
}

/// Body of `POST /vendors` and `PUT /vendors/{id}`.
class VendorRequest {
  final String name;
  final String? description;
  final String? contactPerson;
  final String? contactNumber;
  final String? email;
  final String? address;
  final String? gstNumber;
  final String? notes;
  final bool isActive;

  const VendorRequest({
    required this.name,
    this.description,
    this.contactPerson,
    this.contactNumber,
    this.email,
    this.address,
    this.gstNumber,
    this.notes,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'contact_person': contactPerson,
        'contact_number': contactNumber,
        'email': email,
        'address': address,
        'gst_number': gstNumber,
        'notes': notes,
        'is_active': isActive,
      };
}

/// Filters of the Purchases list, as on the web filter bar.
class PurchaseFilters extends Equatable {
  final String? search;
  final int? vendorId;
  final int? categoryId;
  final int? purposeId;
  final String? paymentStatus;
  final DateTime? dateFrom;
  final DateTime? dateTo;

  const PurchaseFilters({
    this.search,
    this.vendorId,
    this.categoryId,
    this.purposeId,
    this.paymentStatus,
    this.dateFrom,
    this.dateTo,
  });

  /// Filters set in the filter panel (search is not counted).
  int get activeCount => [
        vendorId,
        categoryId,
        purposeId,
        paymentStatus,
        dateFrom,
        dateTo,
      ].where((v) => v != null).length;

  bool get isEmpty => activeCount == 0 && (search == null || search!.isEmpty);

  Map<String, dynamic> toQuery() => {
        if (search != null && search!.isNotEmpty) 'search': search,
        if (vendorId != null) 'vendor_id': vendorId,
        if (categoryId != null) 'category_id': categoryId,
        if (purposeId != null) 'purpose_id': purposeId,
        if (paymentStatus != null) 'payment_status': paymentStatus,
        if (dateFrom != null) 'date_from': apiDateString(dateFrom!),
        if (dateTo != null) 'date_to': apiDateString(dateTo!),
      };

  PurchaseFilters withSearch(String? value) => PurchaseFilters(
        search: value,
        vendorId: vendorId,
        categoryId: categoryId,
        purposeId: purposeId,
        paymentStatus: paymentStatus,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );

  @override
  List<Object?> get props => [
        search,
        vendorId,
        categoryId,
        purposeId,
        paymentStatus,
        dateFrom,
        dateTo,
      ];
}
