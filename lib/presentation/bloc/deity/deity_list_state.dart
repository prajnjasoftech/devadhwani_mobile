part of 'deity_list_bloc.dart';

enum DeityListStatus { initial, loading, loaded, failure }

class DeityListState extends Equatable {
  final DeityListStatus status;
  final List<DeityDetailModel> deities;
  final int currentPage;
  final bool hasMore;
  final int total;
  final bool isLoadingMore;
  final String? search;
  final DeityType? deityType;

  /// Error that replaced the list (shown full screen with Retry).
  final String? error;

  /// One-off message for a snackbar; cleared right after it is emitted.
  final String? message;

  /// Counts finished first-page loads, so every reload emits a new state
  /// (pull to refresh waits for it) even when the data is unchanged.
  final int loadCount;

  const DeityListState({
    this.status = DeityListStatus.initial,
    this.deities = const [],
    this.currentPage = 1,
    this.hasMore = false,
    this.total = 0,
    this.isLoadingMore = false,
    this.search,
    this.deityType,
    this.error,
    this.message,
    this.loadCount = 0,
  });

  bool get isFiltered => search != null || deityType != null;

  DeityListState copyWith({
    DeityListStatus? status,
    List<DeityDetailModel>? deities,
    int? currentPage,
    bool? hasMore,
    int? total,
    bool? isLoadingMore,
    String? search,
    bool clearSearch = false,
    DeityType? deityType,
    bool clearType = false,
    String? error,
    bool clearError = false,
    String? message,
    bool clearMessage = false,
    int? loadCount,
  }) {
    return DeityListState(
      status: status ?? this.status,
      deities: deities ?? this.deities,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      total: total ?? this.total,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      search: clearSearch ? null : (search ?? this.search),
      deityType: clearType ? null : (deityType ?? this.deityType),
      error: clearError ? null : (error ?? this.error),
      message: clearMessage ? null : (message ?? this.message),
      loadCount: loadCount ?? this.loadCount,
    );
  }

  @override
  List<Object?> get props => [
        status,
        deities,
        currentPage,
        hasMore,
        total,
        isLoadingMore,
        search,
        deityType,
        error,
        message,
        loadCount,
      ];
}
