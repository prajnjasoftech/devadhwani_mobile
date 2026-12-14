import 'package:equatable/equatable.dart';
import '../../core/utils/nakshatra_names.dart';

import '../../shared/enums/booking_status.dart';
import '../../shared/enums/payment_status.dart';

// Helper function to parse amounts that could be either String or num
double _parseAmount(dynamic value) {
  if (value == null) return 0.0;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}

class BookingModel extends Equatable {
  final int id;
  final String bookingNumber;
  final String? bookingDate;
  final String? bookingDateFormatted;
  final String contactName;
  final String? contactNumber;
  final String? contactEmail;
  final String? contactAddress;
  final bool prasadamRequired;
  final BookingStatus bookingStatus;
  final PaymentStatus paymentStatus;
  final double totalAmount;
  final double paidAmount;
  final double balanceAmount;
  final String? totalAmountFormatted;
  final String? paidAmountFormatted;
  final String? balanceAmountFormatted;
  final String? notes;
  final int? createdById;
  final String? createdByName;
  final String? cancelledAt;
  final String? cancellationReason;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<BookingItemModel> items;
  final List<BookingPaymentModel> payments;
  final int? itemsCount;

  const BookingModel({
    required this.id,
    required this.bookingNumber,
    this.bookingDate,
    this.bookingDateFormatted,
    required this.contactName,
    this.contactNumber,
    this.contactEmail,
    this.contactAddress,
    this.prasadamRequired = false,
    required this.bookingStatus,
    required this.paymentStatus,
    required this.totalAmount,
    required this.paidAmount,
    required this.balanceAmount,
    this.totalAmountFormatted,
    this.paidAmountFormatted,
    this.balanceAmountFormatted,
    this.notes,
    this.createdById,
    this.createdByName,
    this.cancelledAt,
    this.cancellationReason,
    this.createdAt,
    this.updatedAt,
    this.items = const [],
    this.payments = const [],
    this.itemsCount,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: json['id'] as int,
      bookingNumber: json['booking_number'] as String,
      bookingDate: json['booking_date'] as String?,
      bookingDateFormatted: json['booking_date_formatted'] as String?,
      // contact_name is nullable on the backend (optional for fully paid bookings)
      contactName: json['contact_name'] as String? ?? '',
      contactNumber: json['contact_number'] as String?,
      contactEmail: json['contact_email'] as String?,
      contactAddress: json['contact_address'] as String?,
      prasadamRequired: json['prasadam_required'] as bool? ?? false,
      bookingStatus: BookingStatus.fromString(
        json['booking_status'] as String? ?? 'confirmed',
      ),
      paymentStatus: PaymentStatus.fromString(
        json['payment_status'] as String? ?? 'pending',
      ),
      totalAmount: _parseAmount(json['total_amount']),
      paidAmount: _parseAmount(json['paid_amount']),
      balanceAmount: _parseAmount(json['balance_amount']),
      totalAmountFormatted: json['total_amount_formatted'] as String?,
      paidAmountFormatted: json['paid_amount_formatted'] as String?,
      balanceAmountFormatted: json['balance_amount_formatted'] as String?,
      notes: json['notes'] as String?,
      createdById: json['created_by']?['id'] as int?,
      createdByName: json['created_by']?['name'] as String?,
      cancelledAt: json['cancelled_at'] as String?,
      cancellationReason: json['cancellation_reason'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      items: (json['items'] as List<dynamic>?)
              ?.map((e) => BookingItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      payments: (json['payments'] as List<dynamic>?)
              ?.map(
                (e) => BookingPaymentModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      itemsCount: json['items_count'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'contact_name': contactName,
      'contact_number': contactNumber,
      'contact_email': contactEmail,
      'contact_address': contactAddress,
      'prasadam_required': prasadamRequired,
      'notes': notes,
    };
  }

  int get itemCount => itemsCount ?? items.length;

  /// Contact name for display; '-' when the booking has none.
  String get displayContactName =>
      contactName.trim().isEmpty ? '-' : contactName;

  bool get isCancelled =>
      bookingStatus == BookingStatus.cancelled || cancelledAt != null;

  @override
  List<Object?> get props => [
        id,
        bookingNumber,
        contactName,
        contactNumber,
        bookingStatus,
        paymentStatus,
        totalAmount,
        paidAmount,
        items,
        payments,
      ];
}

class BookingItemModel extends Equatable {
  final int id;
  final int bookingId;
  final int poojaId;
  final String? poojaName;
  final int? deityId;
  final String? deityName;
  final String startDate;
  final String? endDate;
  final String? startDateFormatted;
  final String? endDateFormatted;
  final String? dateRange;
  final String frequency;
  final String? frequencyLabel;
  final String? monthlyType;
  final int? monthlyDay;
  final String? scheduleLabel;
  final int quantity;
  final double unitAmount;
  final int beneficiaryCount;
  final int occurrenceCount;
  final double totalAmount;
  final String? unitAmountFormatted;
  final String? totalAmountFormatted;
  final String? notes;
  final String status;
  final List<BookingBeneficiaryModel> beneficiaries;
  final List<BookingScheduleModel> schedules;
  final int? schedulesCount;
  final int? completedCount;
  final int? pendingCount;

  const BookingItemModel({
    required this.id,
    required this.bookingId,
    required this.poojaId,
    this.poojaName,
    this.deityId,
    this.deityName,
    required this.startDate,
    this.endDate,
    this.startDateFormatted,
    this.endDateFormatted,
    this.dateRange,
    this.frequency = 'once',
    this.frequencyLabel,
    this.monthlyType,
    this.monthlyDay,
    this.scheduleLabel,
    this.quantity = 1,
    required this.unitAmount,
    this.beneficiaryCount = 1,
    this.occurrenceCount = 1,
    required this.totalAmount,
    this.unitAmountFormatted,
    this.totalAmountFormatted,
    this.notes,
    this.status = 'active',
    this.beneficiaries = const [],
    this.schedules = const [],
    this.schedulesCount,
    this.completedCount,
    this.pendingCount,
  });

  factory BookingItemModel.fromJson(Map<String, dynamic> json) {
    return BookingItemModel(
      id: json['id'] as int,
      bookingId: json['booking_id'] as int,
      poojaId: json['pooja_id'] as int,
      poojaName: json['pooja']?['name'] as String?,
      deityId: json['deity_id'] as int?,
      deityName: json['deity']?['name'] as String?,
      startDate: json['start_date'] as String,
      endDate: json['end_date'] as String?,
      startDateFormatted: json['start_date_formatted'] as String?,
      endDateFormatted: json['end_date_formatted'] as String?,
      dateRange: json['date_range'] as String?,
      frequency: json['frequency'] as String? ?? 'once',
      frequencyLabel: json['frequency_label'] as String?,
      monthlyType: json['monthly_type'] as String?,
      monthlyDay: json['monthly_day'] as int?,
      scheduleLabel: json['schedule_label'] as String?,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitAmount: _parseAmount(json['unit_amount']),
      beneficiaryCount: json['beneficiary_count'] as int? ?? 1,
      occurrenceCount: json['occurrence_count'] as int? ?? 1,
      totalAmount: _parseAmount(json['total_amount']),
      unitAmountFormatted: json['unit_amount_formatted'] as String?,
      totalAmountFormatted: json['total_amount_formatted'] as String?,
      notes: json['notes'] as String?,
      status: json['status'] as String? ?? 'active',
      beneficiaries: (json['beneficiaries'] as List<dynamic>?)
              ?.map(
                (e) =>
                    BookingBeneficiaryModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      schedules: (json['schedules'] as List<dynamic>?)
              ?.map(
                (e) => BookingScheduleModel.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      schedulesCount: json['schedules_count'] as int?,
      completedCount: json['completed_count'] as int?,
      pendingCount: json['pending_count'] as int?,
    );
  }

  bool get isRecurring => frequency != 'once';

  @override
  List<Object?> get props => [
        id,
        bookingId,
        poojaId,
        startDate,
        unitAmount,
        beneficiaryCount,
        totalAmount,
        status,
        beneficiaries,
        schedules,
      ];
}

class BookingScheduleModel extends Equatable {
  final int id;
  final String scheduledDate;
  final String? scheduledDateFormatted;
  final String status;
  final String? completedAt;
  final String? completedAtFormatted;

  const BookingScheduleModel({
    required this.id,
    required this.scheduledDate,
    this.scheduledDateFormatted,
    this.status = 'pending',
    this.completedAt,
    this.completedAtFormatted,
  });

  factory BookingScheduleModel.fromJson(Map<String, dynamic> json) {
    return BookingScheduleModel(
      id: json['id'] as int,
      scheduledDate: json['scheduled_date'] as String,
      scheduledDateFormatted: json['scheduled_date_formatted'] as String?,
      status: json['status'] as String? ?? 'pending',
      completedAt: json['completed_at'] as String?,
      completedAtFormatted: json['completed_at_formatted'] as String?,
    );
  }

  bool get isCompleted => status == 'completed';
  bool get isPending => status == 'pending';

  @override
  List<Object?> get props => [id, scheduledDate, status, completedAt];
}

class BookingBeneficiaryModel extends Equatable {
  final int id;
  final int bookingItemId;
  final String name;
  final int? nakshathraId;
  final String? nakshathraName;
  final String? nakshathraNameMalayalam;
  final String? gothram;
  final String? notes;

  const BookingBeneficiaryModel({
    required this.id,
    required this.bookingItemId,
    required this.name,
    this.nakshathraId,
    this.nakshathraName,
    this.nakshathraNameMalayalam,
    this.gothram,
    this.notes,
  });

  factory BookingBeneficiaryModel.fromJson(Map<String, dynamic> json) {
    return BookingBeneficiaryModel(
      id: json['id'] as int,
      bookingItemId: json['booking_item_id'] as int,
      name: json['name'] as String,
      nakshathraId: json['nakshathra_id'] as int?,
      nakshathraName:
          malayalamNakshatraName(json['nakshathra']?['name'] as String?),
      nakshathraNameMalayalam: json['nakshathra']?['malayalam_name'] as String?,
      gothram: json['gothram'] as String?,
      notes: json['notes'] as String?,
    );
  }

  @override
  List<Object?> get props =>
      [id, bookingItemId, name, nakshathraId, gothram, notes];
}

class BookingPaymentModel extends Equatable {
  final int id;
  final int bookingId;
  final double amount;
  final String? amountFormatted;
  final String paymentMethod;
  final String? paymentMethodLabel;
  final String paymentDate;
  final String? paymentDateFormatted;
  final String? referenceNumber;
  final String? notes;
  final int? receivedById;
  final String? receivedByName;
  final DateTime? createdAt;

  const BookingPaymentModel({
    required this.id,
    required this.bookingId,
    required this.amount,
    this.amountFormatted,
    required this.paymentMethod,
    this.paymentMethodLabel,
    required this.paymentDate,
    this.paymentDateFormatted,
    this.referenceNumber,
    this.notes,
    this.receivedById,
    this.receivedByName,
    this.createdAt,
  });

  factory BookingPaymentModel.fromJson(Map<String, dynamic> json) {
    return BookingPaymentModel(
      id: json['id'] as int,
      bookingId: json['booking_id'] as int,
      amount: _parseAmount(json['amount']),
      amountFormatted: json['amount_formatted'] as String?,
      paymentMethod: json['payment_method'] as String,
      paymentMethodLabel: json['payment_method_label'] as String?,
      paymentDate: json['payment_date'] as String,
      paymentDateFormatted: json['payment_date_formatted'] as String?,
      referenceNumber: json['reference_number'] as String?,
      notes: json['notes'] as String?,
      receivedById: json['received_by']?['id'] as int?,
      receivedByName: json['received_by']?['name'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [
        id,
        bookingId,
        amount,
        paymentMethod,
        paymentDate,
        referenceNumber,
        createdAt
      ];
}
