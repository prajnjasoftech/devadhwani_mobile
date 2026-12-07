part of 'booking_detail_bloc.dart';

abstract class BookingDetailEvent extends Equatable {
  const BookingDetailEvent();

  @override
  List<Object?> get props => [];
}

class LoadBookingDetail extends BookingDetailEvent {
  final int bookingId;

  const LoadBookingDetail(this.bookingId);

  @override
  List<Object?> get props => [bookingId];
}

class RefreshBookingDetail extends BookingDetailEvent {}

class AddPaymentToBooking extends BookingDetailEvent {
  final Map<String, dynamic> paymentData;

  const AddPaymentToBooking(this.paymentData);

  @override
  List<Object?> get props => [paymentData];
}
