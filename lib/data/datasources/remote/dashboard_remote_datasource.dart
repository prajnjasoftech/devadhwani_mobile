import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/dashboard_stats_model.dart';

abstract class DashboardRemoteDataSource {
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

class DashboardRemoteDataSourceImpl implements DashboardRemoteDataSource {
  final ApiClient _apiClient;

  DashboardRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<Either<Failure, DashboardStatsModel>> getStats() async {
    return _apiClient.get(
      path: ApiConfig.dashboardStats,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        // Handle both direct object and wrapped in 'data' key
        final statsData = data['data'] ?? data;
        return DashboardStatsModel.fromJson(statsData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, FinancialSummary>> getSummary({
    String? startDate,
    String? endDate,
  }) async {
    final queryParams = <String, dynamic>{};
    if (startDate != null) queryParams['start_date'] = startDate;
    if (endDate != null) queryParams['end_date'] = endDate;

    return _apiClient.get(
      path: ApiConfig.dashboardSummary,
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final summaryData = data['data'] ?? data;
        return FinancialSummary.fromJson(summaryData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, DashboardCharts>> getCharts({
    String? startDate,
    String? endDate,
  }) async {
    final queryParams = <String, dynamic>{};
    if (startDate != null) queryParams['start_date'] = startDate;
    if (endDate != null) queryParams['end_date'] = endDate;

    return _apiClient.get(
      path: ApiConfig.dashboardCharts,
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final chartData = data['data'] ?? data;
        return DashboardCharts.fromJson(chartData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, List<TodayScheduleItem>>> getTodaySchedule() async {
    return _apiClient.get(
      path: ApiConfig.dashboardToday,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? [];
        return items
            .map((e) => TodayScheduleItem.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<Either<Failure, List<RecentBooking>>> getRecentBookings() async {
    return _apiClient.get(
      path: ApiConfig.dashboardRecentBookings,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? [];
        return items
            .map((e) => RecentBooking.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
  }
}
