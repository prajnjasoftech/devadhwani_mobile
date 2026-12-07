part of 'report_bloc.dart';

abstract class ReportState extends Equatable {
  const ReportState();

  @override
  List<Object?> get props => [];
}

class ReportInitial extends ReportState {}

class ReportLoading extends ReportState {}

class ReportLoaded extends ReportState {
  final DailyReportModel dailyReport;
  final DateTime selectedDate;
  final bool isRefreshing;
  final String? message;

  const ReportLoaded({
    required this.dailyReport,
    required this.selectedDate,
    this.isRefreshing = false,
    this.message,
  });

  ReportLoaded copyWith({
    DailyReportModel? dailyReport,
    DateTime? selectedDate,
    bool? isRefreshing,
    String? message,
    bool clearMessage = false,
  }) {
    return ReportLoaded(
      dailyReport: dailyReport ?? this.dailyReport,
      selectedDate: selectedDate ?? this.selectedDate,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [dailyReport, selectedDate, isRefreshing, message];
}

class ReportError extends ReportState {
  final String message;

  const ReportError(this.message);

  @override
  List<Object?> get props => [message];
}
