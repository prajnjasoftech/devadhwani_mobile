part of 'pooja_list_bloc.dart';

enum PoojaListStatus { initial, loading, loaded, failure }

class PoojaListState extends Equatable {
  final PoojaListStatus status;
  final List<PoojaDetailModel> poojas;
  final int currentPage;
  final bool hasMore;
  final int total;
  final bool isLoadingMore;
  final String? search;
  final int? deityId;
  final PoojaFrequency? frequency;

  /// Error that replaced the list (shown full screen with Retry).
  final String? error;

  /// One-off message for a snackbar; cleared right after it is emitted.
  final String? message;

  /// Counts finished first-page loads, so every reload emits a new state
  /// (pull to refresh waits for it) even when the data is unchanged.
  final int loadCount;

  /// Counts successful deletes, so the page can refresh the booking
  /// form's pooja list after one.
  final int deletedCount;

  const PoojaListState({
    this.status = PoojaListStatus.initial,
    this.poojas = const [],
    this.currentPage = 1,
    this.hasMore = false,
    this.total = 0,
    this.isLoadingMore = false,
    this.search,
    this.deityId,
    this.frequency,
    this.error,
    this.message,
    this.loadCount = 0,
    this.deletedCount = 0,
  });

  bool get isFiltered => search != null || deityId != null || frequency != null;

  PoojaListState copyWith({
    PoojaListStatus? status,
    List<PoojaDetailModel>? poojas,
    int? currentPage,
    bool? hasMore,
    int? total,
    bool? isLoadingMore,
    String? search,
    bool clearSearch = false,
    int? deityId,
    bool clearDeity = false,
    PoojaFrequency? frequency,
    bool clearFrequency = false,
    String? error,
    bool clearError = false,
    String? message,
    bool clearMessage = false,
    int? loadCount,
    int? deletedCount,
  }) {
    return PoojaListState(
      status: status ?? this.status,
      poojas: poojas ?? this.poojas,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      total: total ?? this.total,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      search: clearSearch ? null : (search ?? this.search),
      deityId: clearDeity ? null : (deityId ?? this.deityId),
      frequency: clearFrequency ? null : (frequency ?? this.frequency),
      error: clearError ? null : (error ?? this.error),
      message: clearMessage ? null : (message ?? this.message),
      loadCount: loadCount ?? this.loadCount,
      deletedCount: deletedCount ?? this.deletedCount,
    );
  }

  @override
  List<Object?> get props => [
        status,
        poojas,
        currentPage,
        hasMore,
        total,
        isLoadingMore,
        search,
        deityId,
        frequency,
        error,
        message,
        loadCount,
        deletedCount,
      ];
}
