import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/deity_detail_model.dart';
import '../../../domain/repositories/deity_repository.dart';

part 'deity_list_event.dart';
part 'deity_list_state.dart';

class DeityListBloc extends Bloc<DeityListEvent, DeityListState> {
  final DeityRepository repository;

  /// Bumped on every fresh load so a slow, older response (e.g. from an
  /// earlier search) can't overwrite a newer one.
  int _requestId = 0;

  DeityListBloc({required this.repository}) : super(const DeityListState()) {
    on<LoadDeities>(_onLoad);
    on<SearchDeities>(_onSearch);
    on<FilterDeityType>(_onFilterType);
    on<LoadMoreDeities>(_onLoadMore);
    on<DeleteDeity>(_onDelete);
  }

  Future<void> _fetchFirstPage(
    Emitter<DeityListState> emit,
    DeityListState next, {
    bool showLoading = true,
  }) async {
    final requestId = ++_requestId;
    emit(
      next.copyWith(
        status: showLoading ? DeityListStatus.loading : next.status,
        clearError: true,
      ),
    );

    final result = await repository.getDeities(
      search: next.search,
      deityType: next.deityType,
    );
    if (requestId != _requestId) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: DeityListStatus.failure,
          error: failure.message,
          loadCount: state.loadCount + 1,
        ),
      ),
      (response) => emit(
        state.copyWith(
          status: DeityListStatus.loaded,
          deities: response.data,
          currentPage: response.currentPage,
          hasMore: response.hasMore,
          total: response.total,
          loadCount: state.loadCount + 1,
        ),
      ),
    );
  }

  Future<void> _onLoad(LoadDeities event, Emitter<DeityListState> emit) {
    return _fetchFirstPage(
      emit,
      state,
      showLoading: !event.silent || state.status != DeityListStatus.loaded,
    );
  }

  Future<void> _onSearch(SearchDeities event, Emitter<DeityListState> emit) {
    final query = event.query.trim();
    return _fetchFirstPage(
      emit,
      state.copyWith(
        search: query.isEmpty ? null : query,
        clearSearch: query.isEmpty,
      ),
    );
  }

  Future<void> _onFilterType(
    FilterDeityType event,
    Emitter<DeityListState> emit,
  ) {
    return _fetchFirstPage(
      emit,
      state.copyWith(
        deityType: event.deityType,
        clearType: event.deityType == null,
      ),
    );
  }

  Future<void> _onLoadMore(
    LoadMoreDeities event,
    Emitter<DeityListState> emit,
  ) async {
    if (state.status != DeityListStatus.loaded ||
        !state.hasMore ||
        state.isLoadingMore) {
      return;
    }

    final requestId = _requestId;
    emit(state.copyWith(isLoadingMore: true));

    final result = await repository.getDeities(
      page: state.currentPage + 1,
      search: state.search,
      deityType: state.deityType,
    );
    if (requestId != _requestId) return;

    result.fold(
      (failure) {
        emit(state.copyWith(isLoadingMore: false, message: failure.message));
        emit(state.copyWith(clearMessage: true));
      },
      (response) => emit(
        state.copyWith(
          isLoadingMore: false,
          deities: [...state.deities, ...response.data],
          currentPage: response.currentPage,
          hasMore: response.hasMore,
          total: response.total,
        ),
      ),
    );
  }

  Future<void> _onDelete(
    DeleteDeity event,
    Emitter<DeityListState> emit,
  ) async {
    final result = await repository.deleteDeity(event.deity.id);

    result.fold(
      (failure) => emit(state.copyWith(message: failure.message)),
      (_) => emit(
        state.copyWith(
          deities: state.deities.where((d) => d.id != event.deity.id).toList(),
          total: state.total > 0 ? state.total - 1 : 0,
          message: 'Deity deleted successfully',
        ),
      ),
    );
    emit(state.copyWith(clearMessage: true));
  }
}
