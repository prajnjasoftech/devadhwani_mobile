part of 'booking_detail_bloc.dart';

abstract class BookingDetailState extends Equatable {
  const BookingDetailState();

  @override
  List<Object?> get props => [];
}

class BookingDetailInitial extends BookingDetailState {}

class BookingDetailLoading extends BookingDetailState {}

class BookingDetailLoaded extends BookingDetailState {
  final BookingModel booking;
  final bool isProcessing;
  final String? paymentError;
  final bool paymentSuccess;

  const BookingDetailLoaded(
    this.booking, {
    this.isProcessing = false,
    this.paymentError,
    this.paymentSuccess = false,
  });

  @override
  List<Object?> get props => [
        booking,
        isProcessing,
        paymentError,
        paymentSuccess,
      ];
}

class BookingDetailError extends BookingDetailState {
  final String message;

  const BookingDetailError(this.message);

  @override
  List<Object?> get props => [message];
}
