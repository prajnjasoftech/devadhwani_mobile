import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/devotee_model.dart';
import '../../../domain/repositories/devotee_repository.dart';

part 'devotee_event.dart';
part 'devotee_state.dart';

class DevoteeBloc extends Bloc<DevoteeEvent, DevoteeState> {
  final DevoteeRepository repository;

  DevoteeBloc({required this.repository}) : super(DevoteeInitial()) {
    on<LoadDevotees>(_onLoadDevotees);
    on<RefreshDevotees>(_onRefreshDevotees);
    on<LoadMoreDevotees>(_onLoadMoreDevotees);
    on<SearchDevotees>(_onSearchDevotees);
    on<ClearSearch>(_onClearSearch);
    on<SelectDevotee>(_onSelectDevotee);
    on<CreateDevotee>(_onCreateDevotee);
    on<UpdateDevotee>(_onUpdateDevotee);
    on<DeleteDevotee>(_onDeleteDevotee);
  }

  Future<void> _onLoadDevotees(
    LoadDevotees event,
    Emitter<DevoteeState> emit,
  ) async {
    emit(DevoteeLoading());

    final result = await repository.getDevotees();

    result.fold(
      (failure) => emit(DevoteeError(failure.message)),
      (response) => emit(DevoteeLoaded(
        devotees: response.data,
        hasMore: response.hasMore,
        currentPage: response.currentPage,
      )),
    );
  }

  Future<void> _onRefreshDevotees(
    RefreshDevotees event,
    Emitter<DevoteeState> emit,
  ) async {
    final currentState = state;
    String? searchQuery;

    if (currentState is DevoteeLoaded) {
      searchQuery = currentState.searchQuery;
    }

    final result = await repository.getDevotees(search: searchQuery);

    result.fold(
      (failure) => emit(DevoteeError(failure.message)),
      (response) => emit(DevoteeLoaded(
        devotees: response.data,
        hasMore: response.hasMore,
        currentPage: response.currentPage,
        searchQuery: searchQuery,
      )),
    );
  }

  Future<void> _onLoadMoreDevotees(
    LoadMoreDevotees event,
    Emitter<DevoteeState> emit,
  ) async {
    final currentState = state;
    if (currentState is! DevoteeLoaded || !currentState.hasMore) return;

    emit(currentState.copyWith(isLoadingMore: true));

    final result = await repository.getDevotees(
      page: currentState.currentPage + 1,
      search: currentState.searchQuery,
    );

    result.fold(
      (failure) => emit(currentState.copyWith(
        isLoadingMore: false,
        message: failure.message,
      )),
      (response) => emit(currentState.copyWith(
        devotees: [...currentState.devotees, ...response.data],
        hasMore: response.hasMore,
        currentPage: response.currentPage,
        isLoadingMore: false,
      )),
    );
  }

  Future<void> _onSearchDevotees(
    SearchDevotees event,
    Emitter<DevoteeState> emit,
  ) async {
    final currentState = state;

    if (currentState is DevoteeLoaded) {
      emit(currentState.copyWith(searchQuery: event.query));
    }

    final result = await repository.getDevotees(search: event.query);

    result.fold(
      (failure) => emit(DevoteeError(failure.message)),
      (response) => emit(DevoteeLoaded(
        devotees: response.data,
        hasMore: response.hasMore,
        currentPage: response.currentPage,
        searchQuery: event.query,
      )),
    );
  }

  Future<void> _onClearSearch(
    ClearSearch event,
    Emitter<DevoteeState> emit,
  ) async {
    add(LoadDevotees());
  }

  void _onSelectDevotee(
    SelectDevotee event,
    Emitter<DevoteeState> emit,
  ) {
    final currentState = state;
    if (currentState is DevoteeLoaded) {
      emit(currentState.copyWith(selectedDevotee: event.devotee));
    }
  }

  Future<void> _onCreateDevotee(
    CreateDevotee event,
    Emitter<DevoteeState> emit,
  ) async {
    emit(DevoteeCreating());

    final result = await repository.createDevotee(event.request);

    result.fold(
      (failure) => emit(DevoteeCreateError(failure.message)),
      (devotee) => emit(DevoteeCreated(devotee)),
    );
  }

  Future<void> _onUpdateDevotee(
    UpdateDevotee event,
    Emitter<DevoteeState> emit,
  ) async {
    final currentState = state;
    if (currentState is! DevoteeLoaded) return;

    final result = await repository.updateDevotee(event.id, event.request);

    result.fold(
      (failure) => emit(currentState.copyWith(message: failure.message)),
      (devotee) {
        final updatedList = currentState.devotees.map((d) {
          return d.id == devotee.id ? devotee : d;
        }).toList();

        emit(currentState.copyWith(
          devotees: updatedList,
          selectedDevotee: devotee,
          message: 'Devotee updated successfully',
        ));
      },
    );
  }

  Future<void> _onDeleteDevotee(
    DeleteDevotee event,
    Emitter<DevoteeState> emit,
  ) async {
    final currentState = state;
    if (currentState is! DevoteeLoaded) return;

    final result = await repository.deleteDevotee(event.id);

    result.fold(
      (failure) => emit(currentState.copyWith(message: failure.message)),
      (_) {
        final updatedList =
            currentState.devotees.where((d) => d.id != event.id).toList();

        emit(currentState.copyWith(
          devotees: updatedList,
          clearSelectedDevotee: true,
          message: 'Devotee deleted successfully',
        ));
      },
    );
  }
}
