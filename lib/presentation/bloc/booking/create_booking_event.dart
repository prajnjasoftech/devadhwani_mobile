part of 'create_booking_bloc.dart';

abstract class CreateBookingEvent extends Equatable {
  const CreateBookingEvent();

  @override
  List<Object?> get props => [];
}

// Pooja selection
class UpdatePoojaSelection extends CreateBookingEvent {
  final int poojaId;
  final String poojaName;
  final double unitAmount;
  final bool devoteeRequired;

  const UpdatePoojaSelection({
    required this.poojaId,
    required this.poojaName,
    required this.unitAmount,
    required this.devoteeRequired,
  });

  @override
  List<Object?> get props => [poojaId, poojaName, unitAmount, devoteeRequired];
}

// Deity selection
class UpdateDeitySelection extends CreateBookingEvent {
  final int? deityId;
  final String? deityName;

  const UpdateDeitySelection({
    this.deityId,
    this.deityName,
  });

  @override
  List<Object?> get props => [deityId, deityName];
}

// Frequency
class UpdateFrequency extends CreateBookingEvent {
  final String frequency;

  const UpdateFrequency(this.frequency);

  @override
  List<Object?> get props => [frequency];
}

// Dates
class UpdateDates extends CreateBookingEvent {
  final DateTime? startDate;
  final DateTime? endDate;

  /// Set to clear the end date (a null [endDate] means "unchanged").
  final bool clearEndDate;

  const UpdateDates({this.startDate, this.endDate, this.clearEndDate = false});

  @override
  List<Object?> get props => [startDate, endDate, clearEndDate];
}

// Weekly day
class UpdateWeeklyDay extends CreateBookingEvent {
  final int day;

  const UpdateWeeklyDay(this.day);

  @override
  List<Object?> get props => [day];
}

// Monthly type
class UpdateMonthlyType extends CreateBookingEvent {
  final String type;

  const UpdateMonthlyType(this.type);

  @override
  List<Object?> get props => [type];
}

// Quantity
class UpdateQuantity extends CreateBookingEvent {
  final int quantity;

  const UpdateQuantity(this.quantity);

  @override
  List<Object?> get props => [quantity];
}

// Notes
class UpdateNotes extends CreateBookingEvent {
  final String notes;

  const UpdateNotes(this.notes);

  @override
  List<Object?> get props => [notes];
}

// Devotee search
class SearchDevotees extends CreateBookingEvent {
  final String query;

  const SearchDevotees(this.query);

  @override
  List<Object?> get props => [query];
}

class ClearDevoteeSearch extends CreateBookingEvent {}

// Beneficiary management
class AddBeneficiaryFromDevotee extends CreateBookingEvent {
  final DevoteeModel devotee;

  const AddBeneficiaryFromDevotee(this.devotee);

  @override
  List<Object?> get props => [devotee];
}

class AddManualBeneficiary extends CreateBookingEvent {
  final BeneficiaryInput beneficiary;

  const AddManualBeneficiary(this.beneficiary);

  @override
  List<Object?> get props => [beneficiary];
}

class UpdateBeneficiary extends CreateBookingEvent {
  final int index;
  final BeneficiaryInput beneficiary;

  const UpdateBeneficiary(this.index, this.beneficiary);

  @override
  List<Object?> get props => [index, beneficiary];
}

class RemoveBeneficiary extends CreateBookingEvent {
  final int index;

  const RemoveBeneficiary(this.index);

  @override
  List<Object?> get props => [index];
}

// Auto-fill contact from beneficiary
class AutoFillContactFromBeneficiary extends CreateBookingEvent {
  final int index;

  const AutoFillContactFromBeneficiary(this.index);

  @override
  List<Object?> get props => [index];
}

// Contact info
class UpdateContactInfo extends CreateBookingEvent {
  final String? name;
  final String? phone;
  final String? email;
  final String? address;
  final bool? prasadamRequired;

  const UpdateContactInfo({
    this.name,
    this.phone,
    this.email,
    this.address,
    this.prasadamRequired,
  });

  @override
  List<Object?> get props => [name, phone, email, address, prasadamRequired];
}

// Payment info
class SetPaymentInfo extends CreateBookingEvent {
  final double? amount;
  final String? method;
  final int? accountId;
  final String? reference;
  final String? notes;

  const SetPaymentInfo({
    this.amount,
    this.method,
    this.accountId,
    this.reference,
    this.notes,
  });

  @override
  List<Object?> get props => [amount, method, accountId, reference, notes];
}

// Submit
class SubmitBooking extends CreateBookingEvent {}

// Reset
class ResetBookingForm extends CreateBookingEvent {
  /// Keep contact name, number, email and address ("Same Contact").
  final bool keepContact;

  const ResetBookingForm({this.keepContact = false});

  @override
  List<Object?> get props => [keepContact];
}
