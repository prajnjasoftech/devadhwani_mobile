part of 'booking_list_bloc.dart';

abstract class BookingListState extends Equatable {
  const BookingListState();

  @override
  List<Object?> get props => [];
}

class BookingListInitial extends BookingListState {}

class BookingListLoading extends BookingListState {}

class BookingListLoaded extends BookingListState {
  final PaginatedResponse<BookingModel> bookings;
  final bool isLoadingMore;
  final String? loadMoreError;
  final String? search;
  final String? status;
  final String? paymentStatus;
  final String? dateFrom;
  final String? dateTo;
  final BookingStatsModel? stats;

  const BookingListLoaded({
    required this.bookings,
    this.isLoadingMore = false,
    this.loadMoreError,
    this.search,
    this.status,
    this.paymentStatus,
    this.dateFrom,
    this.dateTo,
    this.stats,
  });

  bool get hasFilters =>
      (search != null && search!.isNotEmpty) ||
      (status != null && status!.isNotEmpty) ||
      (paymentStatus != null && paymentStatus!.isNotEmpty) ||
      (dateFrom != null && dateFrom!.isNotEmpty) ||
      (dateTo != null && dateTo!.isNotEmpty);

  BookingListLoaded copyWith({
    PaginatedResponse<BookingModel>? bookings,
    bool? isLoadingMore,
    String? loadMoreError,
    String? search,
    String? status,
    String? paymentStatus,
  }) {
    return BookingListLoaded(
      bookings: bookings ?? this.bookings,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: loadMoreError,
      search: search ?? this.search,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      dateFrom: dateFrom,
      dateTo: dateTo,
      stats: stats,
    );
  }

  @override
  List<Object?> get props => [
        bookings,
        isLoadingMore,
        loadMoreError,
        search,
        status,
        paymentStatus,
        dateFrom,
        dateTo,
        stats,
      ];
}

class BookingListError extends BookingListState {
  final String message;

  const BookingListError(this.message);

  @override
  List<Object?> get props => [message];
}
