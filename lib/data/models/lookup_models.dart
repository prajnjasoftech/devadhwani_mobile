import 'package:equatable/equatable.dart';
import '../../core/utils/nakshatra_names.dart';

class DeityModel extends Equatable {
  final int id;
  final String name;
  final String? description;
  final String? imageUrl;
  final bool isActive;

  /// main / sub / upadevata
  final String? deityType;

  const DeityModel({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    this.isActive = true,
    this.deityType,
  });

  bool get isMain => deityType == 'main';

  factory DeityModel.fromJson(Map<String, dynamic> json) {
    return DeityModel(
      id: json['id'] as int,
      name: json['name'] as String,
      description: json['description'] as String?,
      imageUrl: json['image_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      deityType: json['deity_type'] as String?,
    );
  }

  @override
  List<Object?> get props =>
      [id, name, description, imageUrl, isActive, deityType];
}

class PoojaModel extends Equatable {
  final int id;
  final String name;
  final String? description;
  final double price;
  final int? durationMinutes;
  final bool requiresDeity;
  final bool devoteeRequired;
  final bool isActive;
  final int? deityId;

  /// Default frequency for bookings of this pooja (once/daily/weekly/monthly)
  final String? frequency;

  /// Temple-set date of the next occurrence (yyyy-MM-dd), if any
  final String? nextPoojaDate;

  /// How often this temple has booked the pooja (0 = never)
  final int bookingCount;

  const PoojaModel({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    this.durationMinutes,
    this.requiresDeity = false,
    this.devoteeRequired = false,
    this.isActive = true,
    this.deityId,
    this.frequency,
    this.nextPoojaDate,
    this.bookingCount = 0,
  });

  DateTime? get nextPoojaDateTime =>
      nextPoojaDate != null ? DateTime.tryParse(nextPoojaDate!) : null;

  factory PoojaModel.fromJson(Map<String, dynamic> json) {
    // API returns 'amount' but we store as 'price'
    final priceValue = json['amount'] ?? json['price'];
    return PoojaModel(
      id: json['id'] as int,
      name: json['name'] as String,
      description: json['description'] as String?,
      price: priceValue is String
          ? double.tryParse(priceValue) ?? 0.0
          : (priceValue as num?)?.toDouble() ?? 0.0,
      durationMinutes: json['duration_minutes'] as int?,
      requiresDeity: json['requires_deity'] as bool? ?? false,
      devoteeRequired: json['devotee_required'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      deityId: json['deity_id'] as int?,
      frequency: json['frequency'] as String?,
      nextPoojaDate: json['next_pooja_date'] as String?,
      bookingCount: (json['booking_count'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        price,
        durationMinutes,
        requiresDeity,
        devoteeRequired,
        isActive,
        deityId,
        frequency,
        nextPoojaDate,
        bookingCount,
      ];
}

class NakshatraModel extends Equatable {
  final int id;
  final String name;
  final String? malayalamName;
  final int? index;

  const NakshatraModel({
    required this.id,
    required this.name,
    this.malayalamName,
    this.index,
  });

  factory NakshatraModel.fromJson(Map<String, dynamic> json) {
    return NakshatraModel(
      id: json['id'] as int,
      name: malayalamNakshatraName(json['name'] as String)!,
      malayalamName: json['malayalam_name'] as String?,
      index: json['index'] as int?,
    );
  }

  String get displayName =>
      malayalamName != null ? '$name ($malayalamName)' : name;

  @override
  List<Object?> get props => [id, name, malayalamName, index];
}

class AccountModel extends Equatable {
  final int id;
  final String accountType;
  final String accountName;
  final bool isUpiAccount;
  final bool isCardAccount;
  final double currentBalance;

  const AccountModel({
    required this.id,
    required this.accountType,
    required this.accountName,
    this.isUpiAccount = false,
    this.isCardAccount = false,
    this.currentBalance = 0.0,
  });

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    // Handle current_balance as string or number
    final balanceValue = json['current_balance'];
    final balance = balanceValue is String
        ? double.tryParse(balanceValue) ?? 0.0
        : (balanceValue as num?)?.toDouble() ?? 0.0;

    return AccountModel(
      id: json['id'] as int,
      accountType: json['account_type'] as String? ?? 'cash',
      accountName: json['account_name'] as String? ?? '',
      isUpiAccount: json['is_upi_account'] as bool? ?? false,
      isCardAccount: json['is_card_account'] as bool? ?? false,
      currentBalance: balance,
    );
  }

  String get displayName {
    if (accountType == 'cash') {
      return 'Cash';
    }
    final List<String> suffixes = [];
    if (isUpiAccount) suffixes.add('UPI');
    if (isCardAccount) suffixes.add('Card');
    return suffixes.isEmpty
        ? accountName
        : '$accountName (${suffixes.join(", ")})';
  }

  @override
  List<Object?> get props => [
        id,
        accountType,
        accountName,
        isUpiAccount,
        isCardAccount,
        currentBalance,
      ];
}
