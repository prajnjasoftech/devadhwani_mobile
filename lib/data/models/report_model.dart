import 'package:equatable/equatable.dart';

class DailyReportModel extends Equatable {
  final DateTime date;
  final ReportSummary bookings;
  final ReportSummary donations;
  final ReportSummary purchases;
  final ReportSummary expenses;
  final double netIncome;
  final List<CollectionBreakdown> collectionsByMethod;
  final List<CategoryBreakdown> donationsByHead;
  final List<CategoryBreakdown> expensesByCategory;

  const DailyReportModel({
    required this.date,
    required this.bookings,
    required this.donations,
    required this.purchases,
    required this.expenses,
    required this.netIncome,
    this.collectionsByMethod = const [],
    this.donationsByHead = const [],
    this.expensesByCategory = const [],
  });

  double get totalIncome => bookings.amount + donations.amount;
  double get totalOutflow => purchases.amount + expenses.amount;

  factory DailyReportModel.fromJson(Map<String, dynamic> json) {
    return DailyReportModel(
      date: DateTime.parse(json['date'] as String),
      bookings: ReportSummary.fromJson(json['bookings'] ?? {}),
      donations: ReportSummary.fromJson(json['donations'] ?? {}),
      purchases: ReportSummary.fromJson(json['purchases'] ?? {}),
      expenses: ReportSummary.fromJson(json['expenses'] ?? {}),
      netIncome: (json['net_income'] as num?)?.toDouble() ?? 0.0,
      collectionsByMethod: (json['collections_by_method'] as List?)
              ?.map((e) => CollectionBreakdown.fromJson(e))
              .toList() ??
          [],
      donationsByHead: (json['donations_by_head'] as List?)
              ?.map((e) => CategoryBreakdown.fromJson(e))
              .toList() ??
          [],
      expensesByCategory: (json['expenses_by_category'] as List?)
              ?.map((e) => CategoryBreakdown.fromJson(e))
              .toList() ??
          [],
    );
  }

  @override
  List<Object?> get props => [
        date,
        bookings,
        donations,
        purchases,
        expenses,
        netIncome,
        collectionsByMethod,
        donationsByHead,
        expensesByCategory,
      ];
}

class ReportSummary extends Equatable {
  final int count;
  final double amount;

  const ReportSummary({
    this.count = 0,
    this.amount = 0.0,
  });

  factory ReportSummary.fromJson(Map<String, dynamic> json) {
    return ReportSummary(
      count: json['count'] as int? ?? 0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  List<Object?> get props => [count, amount];
}

class CollectionBreakdown extends Equatable {
  final String method;
  final double amount;
  final int count;

  const CollectionBreakdown({
    required this.method,
    required this.amount,
    this.count = 0,
  });

  factory CollectionBreakdown.fromJson(Map<String, dynamic> json) {
    return CollectionBreakdown(
      method: json['method'] as String? ?? json['payment_method'] as String? ?? 'Unknown',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      count: json['count'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [method, amount, count];
}

class CategoryBreakdown extends Equatable {
  final String name;
  final double amount;
  final int count;

  const CategoryBreakdown({
    required this.name,
    required this.amount,
    this.count = 0,
  });

  factory CategoryBreakdown.fromJson(Map<String, dynamic> json) {
    return CategoryBreakdown(
      name: json['name'] as String? ?? json['category'] as String? ?? 'Unknown',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      count: json['count'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [name, amount, count];
}
