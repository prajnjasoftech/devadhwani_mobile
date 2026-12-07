import 'package:equatable/equatable.dart';

class ExpenseModel extends Equatable {
  final int id;
  final String expenseNumber;
  final DateTime expenseDate;
  final int categoryId;
  final String? categoryName;
  final String description;
  final double amount;
  final String? paidTo;
  final String paymentMethod;
  final String? referenceNumber;
  final String? notes;
  final DateTime createdAt;

  const ExpenseModel({
    required this.id,
    required this.expenseNumber,
    required this.expenseDate,
    required this.categoryId,
    this.categoryName,
    required this.description,
    required this.amount,
    this.paidTo,
    required this.paymentMethod,
    this.referenceNumber,
    this.notes,
    required this.createdAt,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id'] as int,
      expenseNumber: json['expense_number'] as String,
      expenseDate: DateTime.parse(json['expense_date'] as String),
      categoryId: json['category_id'] as int,
      categoryName: json['category']?['name'] as String? ?? json['category_name'] as String?,
      description: json['description'] as String,
      amount: (json['amount'] as num).toDouble(),
      paidTo: json['paid_to'] as String?,
      paymentMethod: json['payment_method'] as String? ?? 'cash',
      referenceNumber: json['reference_number'] as String?,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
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
        paidTo,
        paymentMethod,
        referenceNumber,
        notes,
        createdAt,
      ];
}

class ExpenseCategoryModel extends Equatable {
  final int id;
  final String name;
  final String? description;

  const ExpenseCategoryModel({
    required this.id,
    required this.name,
    this.description,
  });

  factory ExpenseCategoryModel.fromJson(Map<String, dynamic> json) {
    return ExpenseCategoryModel(
      id: json['id'] as int,
      name: json['name'] as String,
      description: json['description'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, name, description];
}

class CreateExpenseRequest {
  final DateTime expenseDate;
  final int categoryId;
  final String description;
  final double amount;
  final String? paidTo;
  final String paymentMethod;
  final String? referenceNumber;
  final String? notes;

  const CreateExpenseRequest({
    required this.expenseDate,
    required this.categoryId,
    required this.description,
    required this.amount,
    this.paidTo,
    required this.paymentMethod,
    this.referenceNumber,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'expense_date': expenseDate.toIso8601String().split('T')[0],
      'category_id': categoryId,
      'description': description,
      'amount': amount,
      if (paidTo != null) 'paid_to': paidTo,
      'payment_method': paymentMethod,
      if (referenceNumber != null) 'reference_number': referenceNumber,
      if (notes != null) 'notes': notes,
    };
  }
}
