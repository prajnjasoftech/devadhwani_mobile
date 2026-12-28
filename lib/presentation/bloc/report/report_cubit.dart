import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/report_model.dart';
import '../../../domain/repositories/report_repository.dart';

class ReportState extends Equatable {
  final ReportPeriod period;
  final ReportRange range;
  final bool loading;

  /// The report of [range]; null while it loads or after an error, so
  /// figures never appear under the wrong dates.
  final FinancialReport? report;
  final String? error;

  const ReportState({
    required this.period,
    required this.range,
    this.loading = true,
    this.report,
    this.error,
  });

  @override
  List<Object?> get props => [period, range, loading, report, error];
}

class ReportCubit extends Cubit<ReportState> {
  final ReportRepository repository;

  /// Bumped on every load, so a slow older response can't replace a newer.
  int _requestId = 0;

  ReportCubit({required this.repository})
      : super(
          ReportState(
            period: ReportPeriod.today,
            range: ReportRange.of(ReportPeriod.today),
          ),
        );

  Future<void> load() => _load(state.period, state.range);

  Future<void> selectPeriod(ReportPeriod period) =>
      _load(period, ReportRange.of(period));

  Future<void> selectRange(ReportRange range) =>
      _load(ReportPeriod.custom, range);

  Future<void> _load(ReportPeriod period, ReportRange range) async {
    final requestId = ++_requestId;
    emit(
      ReportState(
        period: period,
        range: range,
        // Pulling to refresh keeps the same report on screen.
        report: range == state.range ? state.report : null,
      ),
    );
    final result = await repository.getReport(range);
    if (isClosed || requestId != _requestId) return;
    emit(
      result.fold(
        (failure) => ReportState(
          period: period,
          range: range,
          loading: false,
          error: failure.message,
        ),
        (report) => ReportState(
          period: period,
          range: range,
          loading: false,
          report: report,
        ),
      ),
    );
  }
}
