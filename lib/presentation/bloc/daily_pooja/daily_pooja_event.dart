part of 'daily_pooja_bloc.dart';

abstract class DailyPoojaEvent extends Equatable {
  const DailyPoojaEvent();

  @override
  List<Object?> get props => [];
}

class LoadDailyPoojas extends DailyPoojaEvent {}

class RefreshDailyPoojas extends DailyPoojaEvent {}

class ChangePoojaDate extends DailyPoojaEvent {
  final DateTime date;

  const ChangePoojaDate(this.date);

  @override
  List<Object?> get props => [date];
}

class CompleteSinglePooja extends DailyPoojaEvent {
  final int scheduleId;

  const CompleteSinglePooja(this.scheduleId);

  @override
  List<Object?> get props => [scheduleId];
}

class BatchCompletePoojas extends DailyPoojaEvent {}

class TogglePoojaSelection extends DailyPoojaEvent {
  final int scheduleId;

  const TogglePoojaSelection(this.scheduleId);

  @override
  List<Object?> get props => [scheduleId];
}

class ClearSelection extends DailyPoojaEvent {}
