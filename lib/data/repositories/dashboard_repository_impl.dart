import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../datasources/remote/dashboard_remote_datasource.dart';
import '../models/dashboard_stats_model.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  final DashboardRemoteDataSource _remoteDataSource;

  DashboardRepositoryImpl({
    required DashboardRemoteDataSource remoteDataSource,
  }) : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, DashboardStatsModel>> getStats() async {
    return _remoteDataSource.getStats();
  }

  @override
  Future<Either<Failure, FinancialSummary>> getSummary({
    String? startDate,
    String? endDate,
  }) async {
    return _remoteDataSource.getSummary(
      startDate: startDate,
      endDate: endDate,
    );
  }

  @override
  Future<Either<Failure, DashboardCharts>> getCharts({
    String? startDate,
    String? endDate,
  }) async {
    return _remoteDataSource.getCharts(startDate: startDate, endDate: endDate);
  }

  @override
  Future<Either<Failure, List<TodayScheduleItem>>> getTodaySchedule() async {
    return _remoteDataSource.getTodaySchedule();
  }

  @override
  Future<Either<Failure, List<RecentBooking>>> getRecentBookings() async {
    return _remoteDataSource.getRecentBookings();
  }
}
