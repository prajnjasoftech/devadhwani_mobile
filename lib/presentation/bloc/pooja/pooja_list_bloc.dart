import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/pooja_detail_model.dart';
import '../../../domain/repositories/pooja_repository.dart';

part 'pooja_list_event.dart';
part 'pooja_list_state.dart';

class PoojaListBloc extends Bloc<PoojaListEvent, PoojaListState> {
  final PoojaRepository repository;

  /// Bumped on every fresh load so a slow, older response (e.g. from an
  /// earlier search) can't overwrite a newer one.
  int _requestId = 0;

  PoojaListBloc({required this.repository}) : super(const PoojaListState()) {
    on<LoadPoojas>(_onLoad);
    on<SearchPoojas>(_onSearch);
    on<FilterPoojaDeity>(_onFilterDeity);
    on<FilterPoojaFrequency>(_onFilterFrequency);
    on<LoadMorePoojas>(_onLoadMore);
    on<DeletePooja>(_onDelete);
  }

  Future<void> _fetchFirstPage(
    Emitter<PoojaListState> emit,
    PoojaListState next, {
    bool showLoading = true,
  }) async {
    final requestId = ++_requestId;
    emit(
      next.copyWith(
        status: showLoading ? PoojaListStatus.loading : next.status,
        clearError: true,
      ),
    );

    final result = await repository.getPoojas(
      search: next.search,
      deityId: next.deityId,
      frequency: next.frequency,
    );
    if (requestId != _requestId) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: PoojaListStatus.failure,
          error: failure.message,
          loadCount: state.loadCount + 1,
        ),
      ),
      (response) => emit(
        state.copyWith(
          status: PoojaListStatus.loaded,
          poojas: response.data,
          currentPage: response.currentPage,
          hasMore: response.hasMore,
          total: response.total,
          loadCount: state.loadCount + 1,
        ),
      ),
    );
  }

  Future<void> _onLoad(LoadPoojas event, Emitter<PoojaListState> emit) {
    return _fetchFirstPage(
      emit,
      state,
      showLoading: !event.silent || state.status != PoojaListStatus.loaded,
    );
  }

  Future<void> _onSearch(SearchPoojas event, Emitter<PoojaListState> emit) {
    final query = event.query.trim();
    return _fetchFirstPage(
      emit,
      state.copyWith(
        search: query.isEmpty ? null : query,
        clearSearch: query.isEmpty,
      ),
    );
  }

  Future<void> _onFilterDeity(
    FilterPoojaDeity event,
    Emitter<PoojaListState> emit,
  ) {
    return _fetchFirstPage(
      emit,
      state.copyWith(
        deityId: event.deityId,
        clearDeity: event.deityId == null,
      ),
    );
  }

  Future<void> _onFilterFrequency(
    FilterPoojaFrequency event,
    Emitter<PoojaListState> emit,
  ) {
    return _fetchFirstPage(
      emit,
      state.copyWith(
        frequency: event.frequency,
        clearFrequency: event.frequency == null,
      ),
    );
  }

  Future<void> _onLoadMore(
    LoadMorePoojas event,
    Emitter<PoojaListState> emit,
  ) async {
    if (state.status != PoojaListStatus.loaded ||
        !state.hasMore ||
        state.isLoadingMore) {
      return;
    }

    final requestId = _requestId;
    emit(state.copyWith(isLoadingMore: true));

    final result = await repository.getPoojas(
      page: state.currentPage + 1,
      search: state.search,
      deityId: state.deityId,
      frequency: state.frequency,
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
          poojas: [...state.poojas, ...response.data],
          currentPage: response.currentPage,
          hasMore: response.hasMore,
          total: response.total,
        ),
      ),
    );
  }

  Future<void> _onDelete(
    DeletePooja event,
    Emitter<PoojaListState> emit,
  ) async {
    final result = await repository.deletePooja(event.pooja.id);

    result.fold(
      (failure) => emit(state.copyWith(message: failure.message)),
      (_) => emit(
        state.copyWith(
          poojas: state.poojas.where((p) => p.id != event.pooja.id).toList(),
          total: state.total > 0 ? state.total - 1 : 0,
          message: 'Pooja deleted successfully',
          deletedCount: state.deletedCount + 1,
        ),
      ),
    );
    emit(state.copyWith(clearMessage: true));
  }
}
