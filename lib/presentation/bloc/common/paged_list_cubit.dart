import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../data/models/paginated_response.dart';

typedef PageLoader<T, F> = Future<Either<Failure, PaginatedResponse<T>>>
    Function(int page, F filters);

enum PagedListStatus { initial, loading, loaded, failure }

class PagedListState<T, F> extends Equatable {
  final PagedListStatus status;
  final List<T> items;
  final F filters;
  final int currentPage;
  final bool hasMore;
  final int total;
  final bool isLoadingMore;

  /// Error that replaced the list (shown full screen with Retry).
  final String? error;

  /// One-off snackbar message; cleared right after it is emitted.
  final String? message;

  /// Counts finished first-page loads, so pull to refresh can wait for
  /// the next one even when the data is unchanged.
  final int loadCount;

  const PagedListState({
    required this.filters,
    this.status = PagedListStatus.initial,
    this.items = const [],
    this.currentPage = 1,
    this.hasMore = false,
    this.total = 0,
    this.isLoadingMore = false,
    this.error,
    this.message,
    this.loadCount = 0,
  });

  PagedListState<T, F> copyWith({
    PagedListStatus? status,
    List<T>? items,
    F? filters,
    int? currentPage,
    bool? hasMore,
    int? total,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
    String? message,
    bool clearMessage = false,
    int? loadCount,
  }) {
    return PagedListState<T, F>(
      status: status ?? this.status,
      items: items ?? this.items,
      filters: filters ?? this.filters,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      total: total ?? this.total,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
      message: clearMessage ? null : (message ?? this.message),
      loadCount: loadCount ?? this.loadCount,
    );
  }

  @override
  List<Object?> get props => [
        status,
        items,
        filters,
        currentPage,
        hasMore,
        total,
        isLoadingMore,
        error,
        message,
        loadCount,
      ];
}

/// An infinite-scroll list with filters [F], used by the Purchases,
/// Vendors, Expenses and Expense Categories screens.
class PagedListCubit<T, F> extends Cubit<PagedListState<T, F>> {
  final PageLoader<T, F> _loader;

  /// Bumped on every fresh load so a slow, older response (e.g. from an
  /// earlier search) can't overwrite a newer one.
  int _requestId = 0;

  PagedListCubit(this._loader, F initialFilters)
      : super(PagedListState<T, F>(filters: initialFilters));

  /// Loads the first page. [silent] keeps the current list on screen.
  Future<void> load({bool silent = false}) =>
      _fetchFirstPage(state.filters, silent: silent);

  Future<void> applyFilters(F filters) => _fetchFirstPage(filters);

  Future<void> _fetchFirstPage(F filters, {bool silent = false}) async {
    final requestId = ++_requestId;
    final showLoading = !silent || state.status != PagedListStatus.loaded;
    emit(
      state.copyWith(
        filters: filters,
        status: showLoading ? PagedListStatus.loading : state.status,
        clearError: true,
      ),
    );

    final result = await _loader(1, filters);
    if (isClosed || requestId != _requestId) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: PagedListStatus.failure,
          error: failure.message,
          loadCount: state.loadCount + 1,
        ),
      ),
      (page) => emit(
        state.copyWith(
          status: PagedListStatus.loaded,
          items: page.data,
          currentPage: page.currentPage,
          hasMore: page.hasMore,
          total: page.total,
          loadCount: state.loadCount + 1,
        ),
      ),
    );
  }

  Future<void> loadMore() async {
    if (state.status != PagedListStatus.loaded ||
        !state.hasMore ||
        state.isLoadingMore) {
      return;
    }
    final requestId = _requestId;
    emit(state.copyWith(isLoadingMore: true));

    final result = await _loader(state.currentPage + 1, state.filters);
    if (isClosed || requestId != _requestId) return;

    result.fold(
      (failure) {
        emit(state.copyWith(isLoadingMore: false, message: failure.message));
        emit(state.copyWith(clearMessage: true));
      },
      (page) => emit(
        state.copyWith(
          isLoadingMore: false,
          items: [...state.items, ...page.data],
          currentPage: page.currentPage,
          hasMore: page.hasMore,
          total: page.total,
        ),
      ),
    );
  }

  /// Swaps in an updated copy of an item (after a payment or a status
  /// toggle) without reloading the list.
  void replaceWhere(bool Function(T item) test, T updated) {
    emit(
      state.copyWith(
        items: [for (final item in state.items) test(item) ? updated : item],
      ),
    );
  }

  void showMessage(String message) {
    emit(state.copyWith(message: message));
    emit(state.copyWith(clearMessage: true));
  }
}
