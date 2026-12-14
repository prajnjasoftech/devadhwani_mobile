import 'package:flutter/material.dart';

import '../../config/theme/app_theme.dart';

enum PaymentStatus {
  unpaid,
  partiallyPaid,
  paid;

  /// Parses the API value. The backend sends `pending` / `partial` / `paid`;
  /// the older `unpaid` / `partially_paid` spellings are still accepted.
  static PaymentStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
      case 'unpaid':
        return PaymentStatus.unpaid;
      case 'partial':
      case 'partially_paid':
      case 'partiallypaid':
        return PaymentStatus.partiallyPaid;
      case 'paid':
        return PaymentStatus.paid;
      default:
        return PaymentStatus.unpaid;
    }
  }

  /// Value the backend uses for `payment_status` (filters, comparisons).
  String get apiValue {
    switch (this) {
      case PaymentStatus.unpaid:
        return 'pending';
      case PaymentStatus.partiallyPaid:
        return 'partial';
      case PaymentStatus.paid:
        return 'paid';
    }
  }

  String get displayName {
    switch (this) {
      case PaymentStatus.unpaid:
        return 'Unpaid';
      case PaymentStatus.partiallyPaid:
        return 'Partial';
      case PaymentStatus.paid:
        return 'Paid';
    }
  }

  Color get color {
    switch (this) {
      case PaymentStatus.unpaid:
        return AppColors.error;
      case PaymentStatus.partiallyPaid:
        return AppColors.partiallyPaid;
      case PaymentStatus.paid:
        return AppColors.success;
    }
  }

  Color get backgroundColor {
    return color.withOpacity(0.1);
  }

  IconData get icon {
    switch (this) {
      case PaymentStatus.unpaid:
        return Icons.money_off;
      case PaymentStatus.partiallyPaid:
        return Icons.payments_outlined;
      case PaymentStatus.paid:
        return Icons.paid;
    }
  }
}
