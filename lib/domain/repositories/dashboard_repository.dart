import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../data/models/dashboard_stats_model.dart';

abstract class DashboardRepository {
  Future<Either<Failure, DashboardStatsModel>> getStats();
  Future<Either<Failure, FinancialSummary>> getSummary({
    String? startDate,
    String? endDate,
  });
  Future<Either<Failure, DashboardCharts>> getCharts({
    String? startDate,
    String? endDate,
  });
  Future<Either<Failure, List<TodayScheduleItem>>> getTodaySchedule();
  Future<Either<Failure, List<RecentBooking>>> getRecentBookings();
}
