part of 'create_booking_bloc.dart';

class CreateBookingState extends Equatable {
  // Pooja details
  final int? poojaId;
  final String? poojaName;
  final int? deityId;
  final String? deityName;
  final double unitAmount;
  final bool devoteeRequired;
  final int quantity;
  final String frequency;
  final DateTime startDate;
  final DateTime? endDate;
  final int? weeklyDay;
  final String? monthlyType;
  final String? notes;

  // Beneficiaries
  final List<BeneficiaryInput> beneficiaries;

  // Devotee search
  final List<DevoteeModel> devoteeSearchResults;
  final bool isSearchingDevotees;

  // Contact info
  final String contactName;
  final String contactNumber;
  final String? contactEmail;
  final String? contactAddress;
  final bool prasadamRequired;

  // Payment
  final double? paymentAmount;
  final String? paymentMethod;
  final int? accountId;
  final String? paymentReference;
  final String? paymentNotes;

  // Form state
  final bool isSubmitting;
  final String? error;
  final BookingModel? createdBooking;

  CreateBookingState({
    this.poojaId,
    this.poojaName,
    this.deityId,
    this.deityName,
    this.unitAmount = 0,
    this.devoteeRequired = false,
    this.quantity = 1,
    this.frequency = 'once',
    DateTime? startDate,
    this.endDate,
    this.weeklyDay,
    this.monthlyType,
    this.notes,
    this.beneficiaries = const [],
    this.devoteeSearchResults = const [],
    this.isSearchingDevotees = false,
    this.contactName = '',
    this.contactNumber = '',
    this.contactEmail,
    this.contactAddress,
    this.prasadamRequired = false,
    this.paymentAmount,
    this.paymentMethod,
    this.accountId,
    this.paymentReference,
    this.paymentNotes,
    this.isSubmitting = false,
    this.error,
    this.createdBooking,
  }) : startDate = startDate ?? DateTime.now();

  /// Calculate number of occurrences based on frequency and dates
  /// Mirrors BookingService::determineScheduleType on the backend so the
  /// total shown here matches what the server charges. Dates only: the start
  /// date can carry a time of day (it defaults to DateTime.now()).
  int get occurrences {
    if (frequency == 'once' || endDate == null) return 1;

    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate!.year, endDate!.month, endDate!.day);
    if (end.isBefore(start)) return 1;

    switch (frequency) {
      case 'daily':
        // Whole days, counted in UTC so DST changes can't shift the result.
        return DateTime.utc(end.year, end.month, end.day)
                .difference(DateTime.utc(start.year, start.month, start.day))
                .inDays +
            1;
      case 'weekly':
        // Number of times the chosen weekday (0 = Sunday) falls in the range.
        final weekday = weeklyDay ?? start.weekday % 7;
        var count = 0;
        var current = start;
        while (current.weekday % 7 != weekday && !current.isAfter(end)) {
          current = DateTime(current.year, current.month, current.day + 1);
        }
        while (!current.isAfter(end)) {
          count++;
          current = DateTime(current.year, current.month, current.day + 7);
        }
        return count < 1 ? 1 : count;
      case 'monthly':
        // Whole months between the dates, plus the first one.
        var months =
            (end.year - start.year) * 12 + (end.month - start.month);
        if (end.day < start.day) months--;
        return months < 0 ? 1 : months + 1;
      default:
        return 1;
    }
  }

  /// Total amount = price × quantity × max(1, devotees) × occurrences
  double get totalAmount {
    final devoteeCount = beneficiaries.isEmpty ? 1 : beneficiaries.length;
    return unitAmount * quantity * devoteeCount * occurrences;
  }

  /// Balance = total - payment
  double get balance {
    return totalAmount - (paymentAmount ?? 0);
  }

  /// Reasons contact details are mandatory, matching the backend rule in
  /// BookingService: a balance is left, the pooja recurs, or prasadam must be
  /// sent. [payment] overrides [paymentAmount] (the page passes the live
  /// value of the payment field, which is only synced to the bloc on submit).
  List<String> contactRequiredReasons([double? payment]) {
    final paid = payment ?? paymentAmount ?? 0;
    return [
      if (totalAmount - paid > 0) 'partial payment',
      if (frequency != 'once') 'recurring poojas',
      if (prasadamRequired) 'sending prasadam',
    ];
  }

  bool isContactRequired([double? payment]) =>
      contactRequiredReasons(payment).isNotEmpty;

  bool get isValid => validationError == null;

  String? get validationError {
    if (poojaId == null) return 'Please select a pooja';
    if (devoteeRequired && beneficiaries.isEmpty) {
      return 'Please add at least one devotee';
    }
    if (frequency != 'once' && endDate == null) {
      return 'End date is required for recurring bookings';
    }
    if (frequency == 'monthly' &&
        monthlyType == 'nakshatra' &&
        (beneficiaries.isEmpty || beneficiaries.first.nakshathraId == null)) {
      return 'Select the first devotee\'s nakshatra for a nakshatra-based monthly pooja';
    }
    final reasons = contactRequiredReasons();
    if (reasons.isNotEmpty) {
      if (contactName.trim().isEmpty || contactNumber.trim().isEmpty) {
        return 'Contact name and number are required for ${reasons.join(', ')}';
      }
    }
    if (contactNumber.trim().isNotEmpty &&
        !Validators.isValidIndianMobile(contactNumber)) {
      return 'Enter a valid 10-digit mobile number (starting with 6-9)';
    }
    if (prasadamRequired && (contactAddress?.trim().isEmpty ?? true)) {
      return 'Delivery address is required for sending prasadam';
    }
    return null;
  }

  CreateBookingState copyWith({
    int? poojaId,
    String? poojaName,
    int? deityId,
    String? deityName,
    double? unitAmount,
    bool? devoteeRequired,
    int? quantity,
    String? frequency,
    DateTime? startDate,
    DateTime? endDate,
    int? weeklyDay,
    String? monthlyType,
    String? notes,
    List<BeneficiaryInput>? beneficiaries,
    List<DevoteeModel>? devoteeSearchResults,
    bool? isSearchingDevotees,
    String? contactName,
    String? contactNumber,
    String? contactEmail,
    String? contactAddress,
    bool? prasadamRequired,
    double? paymentAmount,
    String? paymentMethod,
    int? accountId,
    String? paymentReference,
    String? paymentNotes,
    bool? isSubmitting,
    String? error,
    BookingModel? createdBooking,
    // Nullable reset flags
    bool clearDeityId = false,
    bool clearEndDate = false,
    bool clearWeeklyDay = false,
    bool clearMonthlyType = false,
  }) {
    return CreateBookingState(
      poojaId: poojaId ?? this.poojaId,
      poojaName: poojaName ?? this.poojaName,
      deityId: clearDeityId ? null : (deityId ?? this.deityId),
      deityName: clearDeityId ? null : (deityName ?? this.deityName),
      unitAmount: unitAmount ?? this.unitAmount,
      devoteeRequired: devoteeRequired ?? this.devoteeRequired,
      quantity: quantity ?? this.quantity,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      weeklyDay: clearWeeklyDay ? null : (weeklyDay ?? this.weeklyDay),
      monthlyType: clearMonthlyType ? null : (monthlyType ?? this.monthlyType),
      notes: notes ?? this.notes,
      beneficiaries: beneficiaries ?? this.beneficiaries,
      devoteeSearchResults: devoteeSearchResults ?? this.devoteeSearchResults,
      isSearchingDevotees: isSearchingDevotees ?? this.isSearchingDevotees,
      contactName: contactName ?? this.contactName,
      contactNumber: contactNumber ?? this.contactNumber,
      contactEmail: contactEmail ?? this.contactEmail,
      contactAddress: contactAddress ?? this.contactAddress,
      prasadamRequired: prasadamRequired ?? this.prasadamRequired,
      paymentAmount: paymentAmount ?? this.paymentAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      accountId: accountId ?? this.accountId,
      paymentReference: paymentReference ?? this.paymentReference,
      paymentNotes: paymentNotes ?? this.paymentNotes,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: error,
      createdBooking: createdBooking ?? this.createdBooking,
    );
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'contact_name': contactName,
      'contact_number': contactNumber,
      'items': [
        {
          'pooja_id': poojaId,
          if (deityId != null) 'deity_id': deityId,
          'start_date': startDate.toIso8601String().split('T')[0],
          if (endDate != null) 'end_date': endDate!.toIso8601String().split('T')[0],
          'frequency': frequency,
          if (weeklyDay != null) 'weekly_day': weeklyDay,
          if (monthlyType != null) 'monthly_type': monthlyType,
          'quantity': quantity,
          if (notes != null && notes!.isNotEmpty) 'notes': notes,
          if (beneficiaries.isNotEmpty)
            'beneficiaries': beneficiaries.map((e) => e.toJson()).toList(),
        }
      ],
    };

    if (contactEmail != null && contactEmail!.isNotEmpty) {
      data['contact_email'] = contactEmail;
    }
    if (contactAddress != null && contactAddress!.isNotEmpty) {
      data['contact_address'] = contactAddress;
    }
    if (prasadamRequired) {
      data['prasadam_required'] = true;
    }
    if (paymentAmount != null && paymentAmount! > 0) {
      data['payment_amount'] = paymentAmount;
      data['payment_method'] = paymentMethod ?? 'cash';
      if (accountId != null) {
        data['account_id'] = accountId;
      }
      if (paymentReference != null && paymentReference!.isNotEmpty) {
        data['payment_reference'] = paymentReference;
      }
      if (paymentNotes != null && paymentNotes!.isNotEmpty) {
        data['payment_notes'] = paymentNotes;
      }
    }

    return data;
  }

  @override
  List<Object?> get props => [
        poojaId,
        poojaName,
        deityId,
        deityName,
        unitAmount,
        devoteeRequired,
        quantity,
        frequency,
        startDate,
        endDate,
        weeklyDay,
        monthlyType,
        notes,
        beneficiaries,
        devoteeSearchResults,
        isSearchingDevotees,
        contactName,
        contactNumber,
        contactEmail,
        contactAddress,
        prasadamRequired,
        paymentAmount,
        paymentMethod,
        accountId,
        paymentReference,
        paymentNotes,
        isSubmitting,
        error,
        createdBooking,
      ];
}

class BeneficiaryInput extends Equatable {
  final String name;
  final int? nakshathraId;
  final String? nakshathraName;
  final String? nakshathraMalayalamName;
  final String? gothram;
  final String? notes;
  final int? devoteeId; // If selected from search

  const BeneficiaryInput({
    required this.name,
    this.nakshathraId,
    this.nakshathraName,
    this.nakshathraMalayalamName,
    this.gothram,
    this.notes,
    this.devoteeId,
  });

  /// Create from DevoteeModel (when selected from search)
  factory BeneficiaryInput.fromDevotee(DevoteeModel devotee) {
    return BeneficiaryInput(
      name: devotee.name,
      nakshathraId: devotee.nakshatraId,
      nakshathraName: devotee.nakshatraName,
      nakshathraMalayalamName: devotee.nakshatraMalayalamName,
      gothram: devotee.gothram,
      devoteeId: devotee.id,
    );
  }

  /// The nakshatra in Malayalam script, for showing in the form.
  String? get nakshathraDisplay => nakshatraForDisplay(
        malayalam: nakshathraMalayalamName,
        name: nakshathraName,
      );

  BeneficiaryInput copyWith({
    String? name,
    int? nakshathraId,
    String? nakshathraName,
    String? nakshathraMalayalamName,
    String? gothram,
    String? notes,
    int? devoteeId,
  }) {
    return BeneficiaryInput(
      name: name ?? this.name,
      nakshathraId: nakshathraId ?? this.nakshathraId,
      nakshathraName: nakshathraName ?? this.nakshathraName,
      nakshathraMalayalamName:
          nakshathraMalayalamName ?? this.nakshathraMalayalamName,
      gothram: gothram ?? this.gothram,
      notes: notes ?? this.notes,
      devoteeId: devoteeId ?? this.devoteeId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      if (nakshathraId != null) 'nakshathra_id': nakshathraId,
      if (gothram != null && gothram!.isNotEmpty) 'gothram': gothram,
      if (notes != null && notes!.isNotEmpty) 'notes': notes,
      if (devoteeId != null) 'devotee_id': devoteeId,
    };
  }

  @override
  List<Object?> get props => [
        name,
        nakshathraId,
        nakshathraName,
        nakshathraMalayalamName,
        gothram,
        notes,
        devoteeId,
      ];
}
