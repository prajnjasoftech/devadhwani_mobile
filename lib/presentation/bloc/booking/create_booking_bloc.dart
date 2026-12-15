import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/nakshatra_names.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/models/devotee_model.dart';
import '../../../domain/repositories/booking_repository.dart';
import '../../../domain/repositories/devotee_repository.dart';

part 'create_booking_event.dart';
part 'create_booking_state.dart';

class CreateBookingBloc extends Bloc<CreateBookingEvent, CreateBookingState> {
  final BookingRepository _bookingRepository;
  final DevoteeRepository _devoteeRepository;

  CreateBookingBloc({
    required BookingRepository bookingRepository,
    required DevoteeRepository devoteeRepository,
  })  : _bookingRepository = bookingRepository,
        _devoteeRepository = devoteeRepository,
        super(CreateBookingState()) {
    on<UpdatePoojaSelection>(_onUpdatePoojaSelection);
    on<UpdateDeitySelection>(_onUpdateDeitySelection);
    on<UpdateFrequency>(_onUpdateFrequency);
    on<UpdateDates>(_onUpdateDates);
    on<UpdateWeeklyDay>(_onUpdateWeeklyDay);
    on<UpdateMonthlyType>(_onUpdateMonthlyType);
    on<UpdateQuantity>(_onUpdateQuantity);
    on<UpdateNotes>(_onUpdateNotes);
    on<SearchDevotees>(_onSearchDevotees);
    on<ClearDevoteeSearch>(_onClearDevoteeSearch);
    on<AddBeneficiaryFromDevotee>(_onAddBeneficiaryFromDevotee);
    on<AddManualBeneficiary>(_onAddManualBeneficiary);
    on<UpdateBeneficiary>(_onUpdateBeneficiary);
    on<RemoveBeneficiary>(_onRemoveBeneficiary);
    on<AutoFillContactFromBeneficiary>(_onAutoFillContactFromBeneficiary);
    on<UpdateContactInfo>(_onUpdateContactInfo);
    on<SetPaymentInfo>(_onSetPaymentInfo);
    on<SubmitBooking>(_onSubmitBooking);
    on<ResetBookingForm>(_onResetForm);
  }

  void _onUpdatePoojaSelection(
    UpdatePoojaSelection event,
    Emitter<CreateBookingState> emit,
  ) {
    emit(state.copyWith(
      poojaId: event.poojaId,
      poojaName: event.poojaName,
      unitAmount: event.unitAmount,
      devoteeRequired: event.devoteeRequired,
      // Keep devotees already added: they are optional (not forbidden) for
      // poojas that don't require them, and still count towards the total.
    ));
  }

  void _onUpdateDeitySelection(
    UpdateDeitySelection event,
    Emitter<CreateBookingState> emit,
  ) {
    if (event.deityId == null) {
      emit(state.copyWith(clearDeityId: true));
    } else {
      emit(state.copyWith(
        deityId: event.deityId,
        deityName: event.deityName,
      ));
    }
  }

  void _onUpdateFrequency(
    UpdateFrequency event,
    Emitter<CreateBookingState> emit,
  ) {
    emit(state.copyWith(
      frequency: event.frequency,
      // Clear recurring-specific fields when switching to 'once'
      clearEndDate: event.frequency == 'once',
      clearWeeklyDay: event.frequency != 'weekly',
      clearMonthlyType: event.frequency != 'monthly',
    ));
  }

  void _onUpdateDates(
    UpdateDates event,
    Emitter<CreateBookingState> emit,
  ) {
    // Moving the start date past the current end date would make the range
    // invalid (the backend requires end_date >= start_date), so drop the end
    // date and let the user pick it again.
    final newStart = event.startDate ?? state.startDate;
    final newEnd = event.endDate ?? state.endDate;
    final endBeforeStart = newEnd != null &&
        DateTime(newEnd.year, newEnd.month, newEnd.day)
            .isBefore(DateTime(newStart.year, newStart.month, newStart.day));

    emit(state.copyWith(
      startDate: event.startDate,
      endDate: event.endDate,
      clearEndDate: event.clearEndDate || endBeforeStart,
    ));
  }

  void _onUpdateWeeklyDay(
    UpdateWeeklyDay event,
    Emitter<CreateBookingState> emit,
  ) {
    emit(state.copyWith(weeklyDay: event.day));
  }

  void _onUpdateMonthlyType(
    UpdateMonthlyType event,
    Emitter<CreateBookingState> emit,
  ) {
    emit(state.copyWith(monthlyType: event.type));
  }

  void _onUpdateQuantity(
    UpdateQuantity event,
    Emitter<CreateBookingState> emit,
  ) {
    emit(state.copyWith(quantity: event.quantity));
  }

  void _onUpdateNotes(
    UpdateNotes event,
    Emitter<CreateBookingState> emit,
  ) {
    emit(state.copyWith(notes: event.notes));
  }

  Future<void> _onSearchDevotees(
    SearchDevotees event,
    Emitter<CreateBookingState> emit,
  ) async {
    // The backend's /devotees/search only answers from 3 characters.
    if (event.query.trim().length < 3) {
      emit(state.copyWith(
        devoteeSearchResults: [],
        isSearchingDevotees: false,
      ));
      return;
    }

    emit(state.copyWith(isSearchingDevotees: true));

    final result = await _devoteeRepository.searchDevotees(event.query);

    result.fold(
      (failure) => emit(state.copyWith(
        devoteeSearchResults: [],
        isSearchingDevotees: false,
      )),
      (devotees) => emit(state.copyWith(
        devoteeSearchResults: devotees,
        isSearchingDevotees: false,
      )),
    );
  }

  void _onClearDevoteeSearch(
    ClearDevoteeSearch event,
    Emitter<CreateBookingState> emit,
  ) {
    emit(state.copyWith(
      devoteeSearchResults: [],
      isSearchingDevotees: false,
    ));
  }

  void _onAddBeneficiaryFromDevotee(
    AddBeneficiaryFromDevotee event,
    Emitter<CreateBookingState> emit,
  ) {
    final beneficiary = BeneficiaryInput.fromDevotee(event.devotee);
    final beneficiaries = List<BeneficiaryInput>.from(state.beneficiaries)
      ..add(beneficiary);

    // If this is the first beneficiary and contact name is empty,
    // auto-fill contact info
    String? contactName = state.contactName;
    String? contactPhone = state.contactNumber;
    if (state.beneficiaries.isEmpty) {
      if (contactName.isEmpty) {
        contactName = event.devotee.name;
      }
      if (contactPhone.isEmpty && event.devotee.phone != null) {
        contactPhone = event.devotee.phone;
      }
    }

    emit(state.copyWith(
      beneficiaries: beneficiaries,
      devoteeSearchResults: [],
      isSearchingDevotees: false,
      contactName: contactName,
      contactNumber: contactPhone,
    ));
  }

  void _onAddManualBeneficiary(
    AddManualBeneficiary event,
    Emitter<CreateBookingState> emit,
  ) {
    final beneficiaries = List<BeneficiaryInput>.from(state.beneficiaries)
      ..add(event.beneficiary);

    // Auto-fill contact name if empty and this is the first beneficiary
    String? contactName = state.contactName;
    if (state.beneficiaries.isEmpty && contactName.isEmpty) {
      contactName = event.beneficiary.name;
    }

    emit(state.copyWith(
      beneficiaries: beneficiaries,
      contactName: contactName,
    ));
  }

  void _onUpdateBeneficiary(
    UpdateBeneficiary event,
    Emitter<CreateBookingState> emit,
  ) {
    final beneficiaries = List<BeneficiaryInput>.from(state.beneficiaries);
    if (event.index >= 0 && event.index < beneficiaries.length) {
      beneficiaries[event.index] = event.beneficiary;
      emit(state.copyWith(beneficiaries: beneficiaries));
    }
  }

  void _onRemoveBeneficiary(
    RemoveBeneficiary event,
    Emitter<CreateBookingState> emit,
  ) {
    final beneficiaries = List<BeneficiaryInput>.from(state.beneficiaries)
      ..removeAt(event.index);
    emit(state.copyWith(beneficiaries: beneficiaries));
  }

  void _onAutoFillContactFromBeneficiary(
    AutoFillContactFromBeneficiary event,
    Emitter<CreateBookingState> emit,
  ) {
    if (event.index >= 0 && event.index < state.beneficiaries.length) {
      final beneficiary = state.beneficiaries[event.index];
      emit(state.copyWith(
        contactName: beneficiary.name,
      ));
    }
  }

  void _onUpdateContactInfo(
    UpdateContactInfo event,
    Emitter<CreateBookingState> emit,
  ) {
    emit(state.copyWith(
      contactName: event.name,
      contactNumber: event.phone,
      contactEmail: event.email,
      contactAddress: event.address,
      prasadamRequired: event.prasadamRequired,
    ));
  }

  void _onSetPaymentInfo(
    SetPaymentInfo event,
    Emitter<CreateBookingState> emit,
  ) {
    emit(state.copyWith(
      paymentAmount: event.amount,
      paymentMethod: event.method,
      accountId: event.accountId,
      paymentReference: event.reference,
      paymentNotes: event.notes,
    ));
  }

  Future<void> _onSubmitBooking(
    SubmitBooking event,
    Emitter<CreateBookingState> emit,
  ) async {
    // Validate before submitting
    final validationError = state.validationError;
    if (validationError != null) {
      emit(state.copyWith(error: validationError));
      return;
    }

    emit(state.copyWith(isSubmitting: true, error: null));

    final data = state.toJson();
    final result = await _bookingRepository.createBooking(data);

    result.fold(
      (failure) => emit(state.copyWith(
        isSubmitting: false,
        error: failure.message,
      )),
      (booking) => emit(state.copyWith(
        isSubmitting: false,
        createdBooking: booking,
      )),
    );
  }

  void _onResetForm(
    ResetBookingForm event,
    Emitter<CreateBookingState> emit,
  ) {
    emit(event.keepContact
        ? CreateBookingState(
            contactName: state.contactName,
            contactNumber: state.contactNumber,
            contactEmail: state.contactEmail,
            contactAddress: state.contactAddress,
          )
        : CreateBookingState());
  }
}
