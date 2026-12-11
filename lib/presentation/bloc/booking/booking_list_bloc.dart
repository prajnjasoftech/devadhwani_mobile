import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/booking_model.dart';
import '../../../data/models/booking_stats_model.dart';
import '../../../data/models/paginated_response.dart';
import '../../../domain/repositories/booking_repository.dart';

part 'booking_list_event.dart';
part 'booking_list_state.dart';

class BookingListBloc extends Bloc<BookingListEvent, BookingListState> {
  final BookingRepository _repository;

  BookingListBloc({required BookingRepository repository})
      : _repository = repository,
        super(BookingListInitial()) {
    on<LoadBookings>(_onLoadBookings);
    on<LoadMoreBookings>(_onLoadMoreBookings);
    on<RefreshBookings>(_onRefreshBookings);
    on<SearchBookings>(_onSearchBookings);
    on<FilterBookings>(_onFilterBookings);
  }

  String? _currentSearch;
  String? _currentStatus;
  String? _currentPaymentStatus;
  String? _currentDateFrom;
  String? _currentDateTo;
  BookingStatsModel? _stats;

  /// Loads the summary cards (today / month / outstanding). Failures are
  /// ignored: the list still works without them.
  Future<void> _loadStats() async {
    final result = await _repository.getBookingStats();
    result.fold((_) {}, (stats) => _stats = stats);
  }

  Future<void> _onLoadBookings(
    LoadBookings event,
    Emitter<BookingListState> emit,
  ) async {
    emit(BookingListLoading());

    _currentSearch = event.search;
    _currentStatus = event.status;
    _currentPaymentStatus = event.paymentStatus;
    _currentDateFrom = event.dateFrom;
    _currentDateTo = event.dateTo;

    final statsLoad = _loadStats();
    final result = await _repository.getBookings(
      page: 1,
      search: _currentSearch,
      status: _currentStatus,
      paymentStatus: _currentPaymentStatus,
      dateFrom: _currentDateFrom,
      dateTo: _currentDateTo,
    );
    await statsLoad;

    result.fold(
      (failure) => emit(BookingListError(failure.message)),
      (response) => emit(BookingListLoaded(
        bookings: response,
        search: _currentSearch,
        status: _currentStatus,
        paymentStatus: _currentPaymentStatus,
        dateFrom: _currentDateFrom,
        dateTo: _currentDateTo,
        stats: _stats,
      )),
    );
  }

  Future<void> _onLoadMoreBookings(
    LoadMoreBookings event,
    Emitter<BookingListState> emit,
  ) async {
    final currentState = state;
    if (currentState is! BookingListLoaded) return;
    if (!currentState.bookings.hasMorePages) return;
    if (currentState.isLoadingMore) return;

    emit(currentState.copyWith(isLoadingMore: true));

    final result = await _repository.getBookings(
      page: currentState.bookings.currentPage + 1,
      search: _currentSearch,
      status: _currentStatus,
      paymentStatus: _currentPaymentStatus,
      dateFrom: _currentDateFrom,
      dateTo: _currentDateTo,
    );

    result.fold(
      (failure) => emit(currentState.copyWith(
        isLoadingMore: false,
        loadMoreError: failure.message,
      )),
      (response) => emit(currentState.copyWith(
        bookings: currentState.bookings.appendData(response),
        isLoadingMore: false,
      )),
    );
  }

  Future<void> _onRefreshBookings(
    RefreshBookings event,
    Emitter<BookingListState> emit,
  ) async {
    final statsLoad = _loadStats();
    final result = await _repository.getBookings(
      page: 1,
      search: _currentSearch,
      status: _currentStatus,
      paymentStatus: _currentPaymentStatus,
      dateFrom: _currentDateFrom,
      dateTo: _currentDateTo,
    );
    await statsLoad;

    result.fold(
      (failure) => emit(BookingListError(failure.message)),
      (response) => emit(BookingListLoaded(
        bookings: response,
        search: _currentSearch,
        status: _currentStatus,
        paymentStatus: _currentPaymentStatus,
        dateFrom: _currentDateFrom,
        dateTo: _currentDateTo,
        stats: _stats,
      )),
    );
  }

  Future<void> _onSearchBookings(
    SearchBookings event,
    Emitter<BookingListState> emit,
  ) async {
    add(LoadBookings(
      search: event.query,
      status: _currentStatus,
      paymentStatus: _currentPaymentStatus,
      dateFrom: _currentDateFrom,
      dateTo: _currentDateTo,
    ));
  }

  Future<void> _onFilterBookings(
    FilterBookings event,
    Emitter<BookingListState> emit,
  ) async {
    add(LoadBookings(
      search: _currentSearch,
      status: event.status,
      paymentStatus: event.paymentStatus,
      dateFrom: event.dateFrom,
      dateTo: event.dateTo,
    ));
  }
}
