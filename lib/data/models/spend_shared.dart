import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

/// Pieces shared by the purchase and expense models: lenient JSON
/// parsing, the stats card numbers and the "record payment" request.
///
/// Laravel sends decimal columns as strings ("150.00") and booleans
/// as 0/1 on some servers, so the parsers accept both forms.

double toDoubleValue(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0;
}

int toIntValue(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString()) ?? 0;
}

int? toNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

bool toBoolValue(dynamic value, {bool fallback = false}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  final text = value.toString().toLowerCase();
  return text == '1' || text == 'true';
}

String? toNullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString();
  return text.isEmpty ? null : text;
}

/// Reads a date-only column ("2026-12-22") as a calendar date.
///
/// Laravel sends such a column as a UTC timestamp of midnight at the
/// server, which runs on Indian time: 22 Dec arrives as
/// "2026-12-21T18:30:00.000000Z". So timestamps are read in Indian time,
/// whatever the phone's own time zone is.
DateTime parseDateOnly(dynamic value) {
  final parsed = DateTime.tryParse(value?.toString() ?? '');
  if (parsed == null) return DateTime.now();
  final day = parsed.isUtc
      ? parsed.add(const Duration(hours: 5, minutes: 30))
      : parsed;
  return DateTime(day.year, day.month, day.day);
}

final _apiDate = DateFormat('yyyy-MM-dd');

String apiDateString(DateTime date) => _apiDate.format(date);

/// Payment methods, with the labels the web forms use.
class SpendPaymentMethod {
  SpendPaymentMethod._();

  static const cash = 'cash';
  static const upi = 'upi';
  static const card = 'card';
  static const bankTransfer = 'bank_transfer';
  static const credit = 'credit';
  static const cheque = 'cheque';
  static const other = 'other';

  static String label(String? method) {
    switch (method) {
      case cash:
        return 'Cash';
      case upi:
        return 'UPI';
      case card:
        return 'Card';
      case bankTransfer:
        return 'Bank Transfer';
      case credit:
        return 'Credit (Pay Later)';
      case cheque:
        return 'Cheque';
      case other:
        return 'Other';
      default:
        return method ?? '-';
    }
  }
}

/// Numbers behind the three cards at the top of the Purchases and
/// Expenses screens (`/purchases/stats`, `/expenses/stats`).
class SpendStats extends Equatable {
  final int todayCount;
  final double todayTotal;
  final int monthCount;
  final double monthTotal;
  final double monthPaid;
  final int pendingCount;
  final double pendingAmount;

  const SpendStats({
    this.todayCount = 0,
    this.todayTotal = 0,
    this.monthCount = 0,
    this.monthTotal = 0,
    this.monthPaid = 0,
    this.pendingCount = 0,
    this.pendingAmount = 0,
  });

  factory SpendStats.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final today = data['today'] as Map<String, dynamic>? ?? const {};
    final month = data['month'] as Map<String, dynamic>? ?? const {};
    final pending = data['pending'] as Map<String, dynamic>? ?? const {};
    return SpendStats(
      todayCount: toIntValue(today['count']),
      todayTotal: toDoubleValue(today['total']),
      monthCount: toIntValue(month['count']),
      monthTotal: toDoubleValue(month['total']),
      monthPaid: toDoubleValue(month['paid']),
      pendingCount: toIntValue(pending['count']),
      pendingAmount: toDoubleValue(pending['amount']),
    );
  }

  @override
  List<Object?> get props => [
        todayCount,
        todayTotal,
        monthCount,
        monthTotal,
        monthPaid,
        pendingCount,
        pendingAmount,
      ];
}

/// Body of `POST /purchases/{id}/payment` and `POST /expenses/{id}/payment`.
class SpendPaymentRequest {
  final double amount;
  final String paymentMethod;
  final int accountId;

  const SpendPaymentRequest({
    required this.amount,
    required this.paymentMethod,
    required this.accountId,
  });

  Map<String, dynamic> toJson() => {
        'amount': amount,
        'payment_method': paymentMethod,
        'account_id': accountId,
      };
}

/// A simple named lookup (purchase category, purchase purpose, expense
/// category) as listed by the `/all` endpoints and the management lists.
class NamedLookup extends Equatable {
  final int id;
  final String name;
  final String? description;
  final bool isActive;

  /// Purchases or expenses using it; only the paginated lists send this.
  final int usageCount;

  const NamedLookup({
    required this.id,
    required this.name,
    this.description,
    this.isActive = true,
    this.usageCount = 0,
  });

  factory NamedLookup.fromJson(Map<String, dynamic> json) {
    return NamedLookup(
      id: toIntValue(json['id']),
      name: json['name']?.toString() ?? '',
      description: toNullableString(json['description']),
      isActive: toBoolValue(json['is_active'], fallback: true),
      usageCount: toIntValue(json['expenses_count'] ?? json['purchases_count']),
    );
  }

  NamedLookup copyWith({bool? isActive}) => NamedLookup(
        id: id,
        name: name,
        description: description,
        isActive: isActive ?? this.isActive,
        usageCount: usageCount,
      );

  @override
  List<Object?> get props => [id, name, description, isActive, usageCount];
}
