part of 'daily_pooja_bloc.dart';

abstract class DailyPoojaState extends Equatable {
  const DailyPoojaState();

  @override
  List<Object?> get props => [];
}

class DailyPoojaInitial extends DailyPoojaState {}

class DailyPoojaLoading extends DailyPoojaState {}

class DailyPoojaLoaded extends DailyPoojaState {
  final DateTime date;
  final List<DailyPoojaScheduleModel> schedules;
  final List<PoojaGroup> groups;
  final DailyPoojaStatsModel stats;
  final Set<int> selectedIds;
  final bool isProcessing;
  final String? error;

  const DailyPoojaLoaded({
    required this.date,
    required this.schedules,
    required this.groups,
    required this.stats,
    this.selectedIds = const {},
    this.isProcessing = false,
    this.error,
  });

  bool get hasSelection => selectedIds.isNotEmpty;

  int get selectableCount =>
      schedules.where((s) => !s.isCompleted).length;

  DailyPoojaLoaded copyWith({
    DateTime? date,
    List<DailyPoojaScheduleModel>? schedules,
    List<PoojaGroup>? groups,
    DailyPoojaStatsModel? stats,
    Set<int>? selectedIds,
    bool? isProcessing,
    String? error,
  }) {
    return DailyPoojaLoaded(
      date: date ?? this.date,
      schedules: schedules ?? this.schedules,
      groups: groups ?? this.groups,
      stats: stats ?? this.stats,
      selectedIds: selectedIds ?? this.selectedIds,
      isProcessing: isProcessing ?? this.isProcessing,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
        date,
        schedules,
        groups,
        stats,
        selectedIds,
        isProcessing,
        error,
      ];
}

class DailyPoojaError extends DailyPoojaState {
  final String message;

  const DailyPoojaError(this.message);

  @override
  List<Object?> get props => [message];
}
