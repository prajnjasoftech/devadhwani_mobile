import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/report_model.dart';
import '../../../domain/repositories/report_repository.dart';

part 'report_event.dart';
part 'report_state.dart';

class ReportBloc extends Bloc<ReportEvent, ReportState> {
  final ReportRepository repository;

  ReportBloc({required this.repository}) : super(ReportInitial()) {
    on<LoadDailyReport>(_onLoadDailyReport);
    on<ChangeDailyReportDate>(_onChangeDailyReportDate);
  }

  Future<void> _onLoadDailyReport(
    LoadDailyReport event,
    Emitter<ReportState> emit,
  ) async {
    emit(ReportLoading());

    final result = await repository.getDailyReport(date: event.date);

    result.fold(
      (failure) => emit(ReportError(failure.message)),
      (report) => emit(ReportLoaded(
        dailyReport: report,
        selectedDate: event.date ?? DateTime.now(),
      )),
    );
  }

  Future<void> _onChangeDailyReportDate(
    ChangeDailyReportDate event,
    Emitter<ReportState> emit,
  ) async {
    final currentState = state;
    if (currentState is ReportLoaded) {
      emit(ReportLoaded(
        dailyReport: currentState.dailyReport,
        selectedDate: event.date,
        isRefreshing: true,
      ));
    }

    final result = await repository.getDailyReport(date: event.date);

    result.fold(
      (failure) {
        if (currentState is ReportLoaded) {
          emit(currentState.copyWith(
            isRefreshing: false,
            message: failure.message,
          ));
        } else {
          emit(ReportError(failure.message));
        }
      },
      (report) => emit(ReportLoaded(
        dailyReport: report,
        selectedDate: event.date,
      )),
    );
  }
}
