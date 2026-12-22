import 'package:equatable/equatable.dart';

import 'spend_shared.dart';

class ExpenseModel extends Equatable {
  final int id;
  final String expenseNumber;
  final DateTime expenseDate;
  final int categoryId;
  final String? categoryName;
  final String description;
  final double amount;

  /// `pending`, `partial` or `paid`.
  final String paymentStatus;
  final double paidAmount;
  final String? paymentMethod;
  final int? accountId;
  final String? accountName;
  final String? referenceNumber;
  final String? paidTo;
  final String? notes;

  const ExpenseModel({
    required this.id,
    required this.expenseNumber,
    required this.expenseDate,
    required this.categoryId,
    this.categoryName,
    required this.description,
    required this.amount,
    required this.paymentStatus,
    required this.paidAmount,
    this.paymentMethod,
    this.accountId,
    this.accountName,
    this.referenceNumber,
    this.paidTo,
    this.notes,
  });

  double get balanceAmount {
    final balance = amount - paidAmount;
    return balance > 0 ? balance : 0;
  }

  bool get isPaid => paymentStatus == 'paid';

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    final category = json['category'] as Map<String, dynamic>?;
    final account = json['account'] as Map<String, dynamic>?;
    return ExpenseModel(
      id: toIntValue(json['id']),
      expenseNumber: json['expense_number']?.toString() ?? '',
      expenseDate: parseDateOnly(json['expense_date']),
      categoryId: toIntValue(json['category_id']),
      categoryName: toNullableString(category?['name']),
      description: json['description']?.toString() ?? '',
      amount: toDoubleValue(json['amount']),
      paymentStatus: json['payment_status']?.toString() ?? 'pending',
      paidAmount: toDoubleValue(json['paid_amount']),
      paymentMethod: toNullableString(json['payment_method']),
      accountId: toNullableInt(json['account_id']),
      accountName: toNullableString(account?['account_name']),
      referenceNumber: toNullableString(json['reference_number']),
      paidTo: toNullableString(json['paid_to']),
      notes: toNullableString(json['notes']),
    );
  }

  @override
  List<Object?> get props => [
        id,
        expenseNumber,
        expenseDate,
        categoryId,
        categoryName,
        description,
        amount,
        paymentStatus,
        paidAmount,
        paymentMethod,
        accountId,
        accountName,
        referenceNumber,
        paidTo,
        notes,
      ];
}

/// Body of `POST /expenses` and `PUT /expenses/{id}`.
class ExpenseRequest {
  final DateTime expenseDate;
  final int categoryId;
  final String description;
  final double amount;
  final String? paidTo;
  final String? referenceNumber;
  final String? notes;

  /// Payment fields are sent only when creating; see PurchaseRequest.
  final double? paidAmount;
  final String? paymentMethod;
  final int? accountId;
  final String paymentStatus;

  const ExpenseRequest({
    required this.expenseDate,
    required this.categoryId,
    required this.description,
    required this.amount,
    this.paidTo,
    this.referenceNumber,
    this.notes,
    this.paidAmount,
    this.paymentMethod,
    this.accountId,
    required this.paymentStatus,
  });

  Map<String, dynamic> toJson() => {
        'expense_date': apiDateString(expenseDate),
        'category_id': categoryId,
        'description': description,
        'amount': amount,
        'paid_to': paidTo,
        'reference_number': referenceNumber,
        'notes': notes,
        'payment_status': paymentStatus,
        if (paidAmount != null) 'paid_amount': paidAmount,
        if (paymentMethod != null) 'payment_method': paymentMethod,
        if (accountId != null) 'account_id': accountId,
      };
}

/// Filters of the Expenses list, as on the web filter bar.
class ExpenseFilters extends Equatable {
  final String? search;
  final int? categoryId;
  final String? paymentStatus;
  final DateTime? dateFrom;
  final DateTime? dateTo;

  const ExpenseFilters({
    this.search,
    this.categoryId,
    this.paymentStatus,
    this.dateFrom,
    this.dateTo,
  });

  int get activeCount => [categoryId, paymentStatus, dateFrom, dateTo]
      .where((v) => v != null)
      .length;

  bool get isEmpty => activeCount == 0 && (search == null || search!.isEmpty);

  Map<String, dynamic> toQuery() => {
        if (search != null && search!.isNotEmpty) 'search': search,
        if (categoryId != null) 'category_id': categoryId,
        if (paymentStatus != null) 'payment_status': paymentStatus,
        if (dateFrom != null) 'date_from': apiDateString(dateFrom!),
        if (dateTo != null) 'date_to': apiDateString(dateTo!),
      };

  ExpenseFilters withSearch(String? value) => ExpenseFilters(
        search: value,
        categoryId: categoryId,
        paymentStatus: paymentStatus,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );

  @override
  List<Object?> get props =>
      [search, categoryId, paymentStatus, dateFrom, dateTo];
}
