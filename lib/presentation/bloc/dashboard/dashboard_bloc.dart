import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/dashboard_stats_model.dart';
import '../../../domain/repositories/dashboard_repository.dart';

part 'dashboard_event.dart';
part 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final DashboardRepository _repository;
  DateFilter _currentFilter = DateFilter.thisMonth;

  DashboardBloc({required DashboardRepository repository})
      : _repository = repository,
        super(DashboardInitial()) {
    on<LoadDashboard>(_onLoadDashboard);
    on<RefreshDashboard>(_onRefreshDashboard);
    on<ChangeDateFilter>(_onChangeDateFilter);
  }

  DateFilter get currentFilter => _currentFilter;

  Future<void> _onLoadDashboard(
    LoadDashboard event,
    Emitter<DashboardState> emit,
  ) async {
    _currentFilter = event.filter;
    emit(DashboardLoading(filter: _currentFilter));
    await _fetchStats(emit, _currentFilter);
  }

  Future<void> _onRefreshDashboard(
    RefreshDashboard event,
    Emitter<DashboardState> emit,
  ) async {
    final currentState = state;
    DashboardStatsModel? previousStats;

    if (currentState is DashboardLoaded) {
      previousStats = currentState.stats;
    }

    emit(DashboardLoading(filter: _currentFilter, previousStats: previousStats));
    await _fetchStats(emit, _currentFilter);
  }

  Future<void> _onChangeDateFilter(
    ChangeDateFilter event,
    Emitter<DashboardState> emit,
  ) async {
    if (_currentFilter == event.filter) return;

    _currentFilter = event.filter;

    final currentState = state;
    DashboardStatsModel? previousStats;

    if (currentState is DashboardLoaded) {
      previousStats = currentState.stats;
    }

    emit(DashboardLoading(filter: _currentFilter, previousStats: previousStats));
    await _fetchStats(emit, _currentFilter);
  }

  Future<void> _fetchStats(Emitter<DashboardState> emit, DateFilter filter) async {
    final dateRange = filter.dateRange;

    // Fetch base stats first
    final statsResult = await _repository.getStats();

    await statsResult.fold(
      (failure) async => emit(DashboardError(failure.message, filter: filter)),
      (stats) async {
        // Fetch the rest in parallel so the dashboard appears sooner
        final summaryFuture = _repository.getSummary(
          startDate: dateRange['start_date'],
          endDate: dateRange['end_date'],
        );
        final chartsFuture = _repository.getCharts(
          startDate: dateRange['start_date'],
          endDate: dateRange['end_date'],
        );
        final todayFuture = _repository.getTodaySchedule();
        final recentFuture = _repository.getRecentBookings();

        final summaryResult = await summaryFuture;
        final chartsResult = await chartsFuture;
        final todayResult = await todayFuture;
        final recentResult = await recentFuture;

        var combinedStats = stats;

        // Add financial summary if available
        summaryResult.fold(
          (_) {}, // Ignore errors
          (FinancialSummary summary) {
            combinedStats = combinedStats.copyWith(financial: summary);
          },
        );

        // Add chart data if available
        chartsResult.fold(
          (_) {}, // Ignore errors: the dashboard still works without charts
          (DashboardCharts charts) {
            combinedStats = combinedStats.copyWith(charts: charts);
          },
        );

        // Add today's schedule if available
        todayResult.fold(
          (_) {}, // Ignore errors
          (List<TodayScheduleItem> schedule) {
            combinedStats = combinedStats.copyWith(todaySchedule: schedule);
          },
        );

        // Add recent bookings if available
        recentResult.fold(
          (_) {}, // Ignore errors
          (List<RecentBooking> bookings) {
            combinedStats = combinedStats.copyWith(recentBookings: bookings);
          },
        );

        emit(DashboardLoaded(
          stats: combinedStats,
          loadedAt: DateTime.now(),
          filter: filter,
        ));
      },
    );
  }
}
