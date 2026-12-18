import 'package:equatable/equatable.dart';

/// How often a pooja is performed (`frequency`: once, daily, weekly,
/// monthly), with the labels the web app shows.
enum PoojaFrequency {
  once('once', 'One Time'),
  daily('daily', 'Daily'),
  weekly('weekly', 'Weekly'),
  monthly('monthly', 'Monthly');

  final String value;
  final String label;

  const PoojaFrequency(this.value, this.label);

  static PoojaFrequency fromValue(String? value) =>
      PoojaFrequency.values.firstWhere(
        (f) => f.value == value,
        orElse: () => PoojaFrequency.once,
      );
}

/// Full pooja record from GET /poojas (PoojaResource), used by the
/// Poojas settings screens. The booking form uses the lighter lookup
/// `PoojaModel` from /poojas/all instead.
class PoojaDetailModel extends Equatable {
  final int id;
  final String name;
  final String? description;
  final int? deityId;
  final String? deityName;
  final PoojaFrequency frequency;
  final String frequencyLabel;

  /// yyyy-MM-dd, or null when no date is set.
  final String? nextPoojaDate;

  /// e.g. "18 Dec 2026".
  final String? nextPoojaDateFormatted;
  final double amount;
  final String amountFormatted;
  final bool devoteeRequired;
  final bool isActive;

  const PoojaDetailModel({
    required this.id,
    required this.name,
    this.description,
    this.deityId,
    this.deityName,
    required this.frequency,
    required this.frequencyLabel,
    this.nextPoojaDate,
    this.nextPoojaDateFormatted,
    required this.amount,
    required this.amountFormatted,
    this.devoteeRequired = false,
    this.isActive = true,
  });

  DateTime? get nextPoojaDateTime =>
      nextPoojaDate != null ? DateTime.tryParse(nextPoojaDate!) : null;

  factory PoojaDetailModel.fromJson(Map<String, dynamic> json) {
    final frequency = PoojaFrequency.fromValue(json['frequency'] as String?);
    // `amount` is a decimal column, so Laravel sends it as a string.
    final rawAmount = json['amount'];
    final amount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount?.toString() ?? '') ?? 0;
    final deity = json['deity'];

    return PoojaDetailModel(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      deityId: (json['deity_id'] as num?)?.toInt(),
      deityName:
          deity is Map<String, dynamic> ? deity['name'] as String? : null,
      frequency: frequency,
      frequencyLabel: json['frequency_label'] as String? ?? frequency.label,
      nextPoojaDate: json['next_pooja_date'] as String?,
      nextPoojaDateFormatted: json['next_pooja_date_formatted'] as String?,
      amount: amount,
      amountFormatted: json['amount_formatted'] as String? ??
          '₹${amount.toStringAsFixed(2)}',
      devoteeRequired:
          json['devotee_required'] == true || json['devotee_required'] == 1,
      isActive: json['is_active'] == true || json['is_active'] == 1,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        deityId,
        deityName,
        frequency,
        frequencyLabel,
        nextPoojaDate,
        nextPoojaDateFormatted,
        amount,
        amountFormatted,
        devoteeRequired,
        isActive,
      ];
}

/// Body for POST /poojas and PUT /poojas/{id}, as the web form sends it.
class PoojaRequest {
  final String name;
  final int? deityId;
  final String? description;
  final PoojaFrequency frequency;

  /// yyyy-MM-dd, or null for no date.
  final String? nextPoojaDate;
  final double amount;
  final bool devoteeRequired;
  final bool isActive;

  const PoojaRequest({
    required this.name,
    this.deityId,
    this.description,
    required this.frequency,
    this.nextPoojaDate,
    required this.amount,
    this.devoteeRequired = false,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'deity_id': deityId,
        'description': description ?? '',
        'frequency': frequency.value,
        // Sent as null to clear a date that was set before.
        'next_pooja_date': nextPoojaDate,
        'amount': amount,
        'devotee_required': devoteeRequired,
        'is_active': isActive,
      };
}
