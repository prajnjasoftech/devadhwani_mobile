part of 'dashboard_bloc.dart';

abstract class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardInitial extends DashboardState {}

class DashboardLoading extends DashboardState {
  final DateFilter filter;
  final DashboardStatsModel? previousStats;

  const DashboardLoading({
    this.filter = DateFilter.thisMonth,
    this.previousStats,
  });

  @override
  List<Object?> get props => [filter, previousStats];
}

class DashboardLoaded extends DashboardState {
  final DashboardStatsModel stats;
  final DateTime loadedAt;
  final DateFilter filter;

  const DashboardLoaded({
    required this.stats,
    required this.loadedAt,
    this.filter = DateFilter.thisMonth,
  });

  @override
  List<Object?> get props => [stats, loadedAt, filter];
}

class DashboardError extends DashboardState {
  final String message;
  final DateFilter filter;

  const DashboardError(this.message, {this.filter = DateFilter.thisMonth});

  @override
  List<Object?> get props => [message, filter];
}
