import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/daily_pooja_model.dart';
import '../../../domain/repositories/daily_pooja_repository.dart';

part 'daily_pooja_event.dart';
part 'daily_pooja_state.dart';

class DailyPoojaBloc extends Bloc<DailyPoojaEvent, DailyPoojaState> {
  final DailyPoojaRepository _repository;

  DailyPoojaBloc({required DailyPoojaRepository repository})
      : _repository = repository,
        super(DailyPoojaInitial()) {
    on<LoadDailyPoojas>(_onLoadDailyPoojas);
    on<RefreshDailyPoojas>(_onRefreshDailyPoojas);
    on<ChangePoojaDate>(_onChangePoojaDate);
    on<CompleteSinglePooja>(_onCompleteSinglePooja);
    on<BatchCompletePoojas>(_onBatchCompletePoojas);
    on<TogglePoojaSelection>(_onTogglePoojaSelection);
    on<ClearSelection>(_onClearSelection);
  }

  DateTime _currentDate = DateTime.now();

  Future<void> _onLoadDailyPoojas(
    LoadDailyPoojas event,
    Emitter<DailyPoojaState> emit,
  ) async {
    emit(DailyPoojaLoading());
    await _fetchSchedules(emit);
  }

  Future<void> _onRefreshDailyPoojas(
    RefreshDailyPoojas event,
    Emitter<DailyPoojaState> emit,
  ) async {
    await _fetchSchedules(emit);
  }

  Future<void> _onChangePoojaDate(
    ChangePoojaDate event,
    Emitter<DailyPoojaState> emit,
  ) async {
    _currentDate = event.date;
    emit(DailyPoojaLoading());
    await _fetchSchedules(emit);
  }

  Future<void> _fetchSchedules(Emitter<DailyPoojaState> emit) async {
    final result = await _repository.getSchedules(
      date: Formatters.apiDate(_currentDate),
    );

    result.fold(
      (failure) => emit(DailyPoojaError(failure.message)),
      (schedules) {
        final groups = _groupSchedules(schedules);
        final stats = _calculateStats(schedules);
        emit(DailyPoojaLoaded(
          date: _currentDate,
          schedules: schedules,
          groups: groups,
          stats: stats,
        ));
      },
    );
  }

  Future<void> _onCompleteSinglePooja(
    CompleteSinglePooja event,
    Emitter<DailyPoojaState> emit,
  ) async {
    final currentState = state;
    if (currentState is! DailyPoojaLoaded) return;

    emit(currentState.copyWith(isProcessing: true));

    final result = await _repository.completePooja(event.scheduleId);

    await result.fold(
      (failure) async {
        emit(currentState.copyWith(
          isProcessing: false,
          error: failure.message,
        ));
      },
      (completedSchedule) async {
        // Refresh the list to get updated data
        await _fetchSchedules(emit);
      },
    );
  }

  Future<void> _onBatchCompletePoojas(
    BatchCompletePoojas event,
    Emitter<DailyPoojaState> emit,
  ) async {
    final currentState = state;
    if (currentState is! DailyPoojaLoaded) return;
    if (currentState.selectedIds.isEmpty) return;

    emit(currentState.copyWith(isProcessing: true));

    final result = await _repository.batchComplete(
      currentState.selectedIds.toList(),
    );

    await result.fold(
      (failure) async {
        emit(currentState.copyWith(
          isProcessing: false,
          error: failure.message,
        ));
      },
      (completedSchedules) async {
        // Refresh the list
        await _fetchSchedules(emit);
      },
    );
  }

  void _onTogglePoojaSelection(
    TogglePoojaSelection event,
    Emitter<DailyPoojaState> emit,
  ) {
    final currentState = state;
    if (currentState is! DailyPoojaLoaded) return;

    final selectedIds = Set<int>.from(currentState.selectedIds);
    if (selectedIds.contains(event.scheduleId)) {
      selectedIds.remove(event.scheduleId);
    } else {
      selectedIds.add(event.scheduleId);
    }

    emit(currentState.copyWith(selectedIds: selectedIds));
  }

  void _onClearSelection(
    ClearSelection event,
    Emitter<DailyPoojaState> emit,
  ) {
    final currentState = state;
    if (currentState is! DailyPoojaLoaded) return;

    emit(currentState.copyWith(selectedIds: {}));
  }

  List<PoojaGroup> _groupSchedules(List<DailyPoojaScheduleModel> schedules) {
    final Map<int, List<DailyPoojaScheduleModel>> poojaMap = {};

    for (final schedule in schedules) {
      poojaMap.putIfAbsent(schedule.poojaId, () => []);
      poojaMap[schedule.poojaId]!.add(schedule);
    }

    return poojaMap.entries.map((entry) {
      final poojaSchedules = entry.value;
      final poojaName = poojaSchedules.first.poojaName;

      // Group by deity within each pooja
      final Map<int?, List<DailyPoojaScheduleModel>> deityMap = {};
      for (final schedule in poojaSchedules) {
        deityMap.putIfAbsent(schedule.deityId, () => []);
        deityMap[schedule.deityId]!.add(schedule);
      }

      final deityGroups = deityMap.entries.map((deityEntry) {
        final deitySchedules = deityEntry.value;
        return DeityGroup(
          deityId: deityEntry.key,
          deityName: deitySchedules.first.deityName,
          schedules: deitySchedules,
        );
      }).toList();

      return PoojaGroup(
        poojaId: entry.key,
        poojaName: poojaName,
        deityGroups: deityGroups,
      );
    }).toList();
  }

  DailyPoojaStatsModel _calculateStats(
      List<DailyPoojaScheduleModel> schedules) {
    final completed = schedules.where((s) => s.isCompleted).length;
    return DailyPoojaStatsModel(
      total: schedules.length,
      completed: completed,
      pending: schedules.length - completed,
    );
  }
}
