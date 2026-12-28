import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/report_model.dart';

abstract class ReportRemoteDataSource {
  Future<Either<Failure, FinancialReport>> getReport(ReportRange range);
}

class ReportRemoteDataSourceImpl implements ReportRemoteDataSource {
  final ApiClient _apiClient;

  ReportRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<Either<Failure, FinancialReport>> getReport(ReportRange range) {
    return _apiClient.get(
      path: ApiConfig.dailyReport,
      queryParameters: range.toQuery(),
      fromJson: (json) => FinancialReport.fromJson(
        (json as Map<String, dynamic>)['data'] as Map<String, dynamic>,
      ),
    );
  }
}
