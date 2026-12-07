part of 'report_bloc.dart';

abstract class ReportEvent extends Equatable {
  const ReportEvent();

  @override
  List<Object?> get props => [];
}

class LoadDailyReport extends ReportEvent {
  final DateTime? date;

  const LoadDailyReport({this.date});

  @override
  List<Object?> get props => [date];
}

class ChangeDailyReportDate extends ReportEvent {
  final DateTime date;

  const ChangeDailyReportDate(this.date);

  @override
  List<Object?> get props => [date];
}
