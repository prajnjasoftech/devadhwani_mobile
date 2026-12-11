import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/booking_model.dart';
import '../../../domain/repositories/booking_repository.dart';

part 'booking_detail_event.dart';
part 'booking_detail_state.dart';

class BookingDetailBloc extends Bloc<BookingDetailEvent, BookingDetailState> {
  final BookingRepository _repository;

  BookingDetailBloc({required BookingRepository repository})
      : _repository = repository,
        super(BookingDetailInitial()) {
    on<LoadBookingDetail>(_onLoadBookingDetail);
    on<RefreshBookingDetail>(_onRefreshBookingDetail);
    on<AddPaymentToBooking>(_onAddPayment);
    on<UpdateBookingDetails>(_onUpdateBookingDetails);
  }

  Future<void> _onLoadBookingDetail(
    LoadBookingDetail event,
    Emitter<BookingDetailState> emit,
  ) async {
    emit(BookingDetailLoading());

    final result = await _repository.getBooking(event.bookingId);

    result.fold(
      (failure) => emit(BookingDetailError(failure.message)),
      (booking) => emit(BookingDetailLoaded(booking)),
    );
  }

  Future<void> _onRefreshBookingDetail(
    RefreshBookingDetail event,
    Emitter<BookingDetailState> emit,
  ) async {
    final currentState = state;
    if (currentState is! BookingDetailLoaded) return;

    final result = await _repository.getBooking(currentState.booking.id);

    result.fold(
      (failure) => emit(BookingDetailError(failure.message)),
      (booking) => emit(BookingDetailLoaded(booking)),
    );
  }

  Future<void> _onAddPayment(
    AddPaymentToBooking event,
    Emitter<BookingDetailState> emit,
  ) async {
    final currentState = state;
    if (currentState is! BookingDetailLoaded) return;

    emit(BookingDetailLoaded(currentState.booking, isProcessing: true));

    final result = await _repository.addPayment(
      currentState.booking.id,
      event.paymentData,
    );

    await result.fold(
      (failure) async {
        emit(BookingDetailLoaded(
          currentState.booking,
          paymentError: failure.message,
        ));
      },
      (payment) async {
        // Refresh booking to get updated balances
        final bookingResult =
            await _repository.getBooking(currentState.booking.id);
        bookingResult.fold(
          (failure) => emit(BookingDetailLoaded(
            currentState.booking,
            paymentSuccess: true,
            lastPayment: payment,
          )),
          (booking) => emit(BookingDetailLoaded(
            booking,
            paymentSuccess: true,
            lastPayment: payment,
          )),
        );
      },
    );
  }

  Future<void> _onUpdateBookingDetails(
    UpdateBookingDetails event,
    Emitter<BookingDetailState> emit,
  ) async {
    final currentState = state;
    if (currentState is! BookingDetailLoaded) return;

    emit(BookingDetailLoaded(currentState.booking, isProcessing: true));

    final result =
        await _repository.updateBooking(currentState.booking.id, event.data);

    await result.fold(
      (failure) async => emit(BookingDetailLoaded(
        currentState.booking,
        updateError: failure.message,
      )),
      (_) async {
        // The update response omits schedules and payments: reload in full.
        final fresh = await _repository.getBooking(currentState.booking.id);
        fresh.fold(
          (failure) => emit(BookingDetailLoaded(
            currentState.booking,
            updateSuccess: true,
          )),
          (booking) => emit(BookingDetailLoaded(booking, updateSuccess: true)),
        );
      },
    );
  }
}
