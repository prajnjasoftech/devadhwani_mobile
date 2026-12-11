part of 'lookup_bloc.dart';

abstract class LookupState extends Equatable {
  const LookupState();

  @override
  List<Object?> get props => [];
}

class LookupInitial extends LookupState {}

class LookupLoading extends LookupState {}

class LookupLoaded extends LookupState {
  final List<DeityModel> deities;
  final List<PoojaModel> poojas;
  final List<NakshatraModel> nakshatras;
  final List<AccountModel> accounts;
  final DateTime loadedAt;

  const LookupLoaded({
    required this.deities,
    required this.poojas,
    required this.nakshatras,
    required this.accounts,
    required this.loadedAt,
  });

  DeityModel? getDeityById(int id) {
    try {
      return deities.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }

  PoojaModel? getPoojaById(int id) {
    try {
      return poojas.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  NakshatraModel? getNakshatraById(int id) {
    try {
      return nakshatras.firstWhere((n) => n.id == id);
    } catch (_) {
      return null;
    }
  }

  AccountModel? getAccountById(int id) {
    try {
      return accounts.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Smart account selection based on payment method
  AccountModel? getDefaultAccountForMethod(String method) {
    if (accounts.isEmpty) return null;

    switch (method) {
      case 'cash':
        // Find cash account
        try {
          return accounts.firstWhere((a) => a.accountType == 'cash');
        } catch (_) {
          return accounts.first;
        }
      case 'upi':
        // Find UPI-enabled bank account
        try {
          return accounts.firstWhere(
              (a) => a.accountType == 'bank' && a.isUpiAccount);
        } catch (_) {
          return _getFirstBankAccount();
        }
      case 'card':
        // Find card-enabled bank account
        try {
          return accounts.firstWhere(
              (a) => a.accountType == 'bank' && a.isCardAccount);
        } catch (_) {
          return _getFirstBankAccount();
        }
      case 'bank_transfer':
        return _getFirstBankAccount();
      default:
        return accounts.first;
    }
  }

  /// Payment methods to offer for bookings, as in the web UI: UPI and Card
  /// only when an account is set up for them.
  List<PaymentMethod> get bookingPaymentMethods => [
        PaymentMethod.cash,
        if (accounts.any((a) => a.isUpiAccount)) PaymentMethod.upi,
        if (accounts.any((a) => a.isCardAccount)) PaymentMethod.card,
        PaymentMethod.bankTransfer,
      ];

  /// Accounts a payment made by [method] can be credited to.
  List<AccountModel> accountsForMethod(String method) {
    switch (method) {
      case 'cash':
        return accounts.where((a) => a.accountType == 'cash').toList();
      case 'upi':
        return accounts.where((a) => a.isUpiAccount).toList();
      case 'card':
        return accounts.where((a) => a.isCardAccount).toList();
      default:
        return accounts.where((a) => a.accountType == 'bank').toList();
    }
  }

  /// Account to pre-select for [method]: the first match, except for bank
  /// transfer, where one is picked only if there is a single bank account.
  AccountModel? defaultBookingAccountForMethod(String method) {
    final matches = accountsForMethod(method);
    if (matches.isEmpty) return null;
    if (method == 'bank_transfer' && matches.length > 1) return null;
    return matches.first;
  }

  AccountModel? _getFirstBankAccount() {
    try {
      return accounts.firstWhere((a) => a.accountType == 'bank');
    } catch (_) {
      return accounts.isNotEmpty ? accounts.first : null;
    }
  }

  @override
  List<Object?> get props => [deities, poojas, nakshatras, accounts, loadedAt];
}

class LookupError extends LookupState {
  final String message;

  const LookupError(this.message);

  @override
  List<Object?> get props => [message];
}
