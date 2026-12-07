part of 'booking_list_bloc.dart';

abstract class BookingListEvent extends Equatable {
  const BookingListEvent();

  @override
  List<Object?> get props => [];
}

class LoadBookings extends BookingListEvent {
  final String? search;
  final String? status;
  final String? paymentStatus;
  final String? dateFrom;
  final String? dateTo;

  const LoadBookings({
    this.search,
    this.status,
    this.paymentStatus,
    this.dateFrom,
    this.dateTo,
  });

  @override
  List<Object?> get props => [search, status, paymentStatus, dateFrom, dateTo];
}

class LoadMoreBookings extends BookingListEvent {}

class RefreshBookings extends BookingListEvent {}

class SearchBookings extends BookingListEvent {
  final String query;

  const SearchBookings(this.query);

  @override
  List<Object?> get props => [query];
}

class FilterBookings extends BookingListEvent {
  final String? status;
  final String? paymentStatus;
  final String? dateFrom;
  final String? dateTo;

  const FilterBookings({
    this.status,
    this.paymentStatus,
    this.dateFrom,
    this.dateTo,
  });

  @override
  List<Object?> get props => [status, paymentStatus, dateFrom, dateTo];
}
