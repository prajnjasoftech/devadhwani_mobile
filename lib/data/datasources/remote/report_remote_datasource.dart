import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/report_model.dart';

abstract class ReportRemoteDataSource {
  Future<Either<Failure, DailyReportModel>> getDailyReport({DateTime? date});
}

class ReportRemoteDataSourceImpl implements ReportRemoteDataSource {
  final ApiClient _apiClient;

  ReportRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<Either<Failure, DailyReportModel>> getDailyReport({DateTime? date}) async {
    final queryParams = <String, dynamic>{};
    if (date != null) {
      queryParams['date'] = date.toIso8601String().split('T')[0];
    }

    return _apiClient.get(
      path: ApiConfig.dailyReport,
      queryParameters: queryParams.isEmpty ? null : queryParams,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final reportData = data['data'] ?? data;
        return DailyReportModel.fromJson(reportData as Map<String, dynamic>);
      },
    );
  }
}
