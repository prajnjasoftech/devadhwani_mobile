import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/daily_pooja_model.dart';

abstract class DailyPoojaRemoteDataSource {
  Future<Either<Failure, List<DailyPoojaScheduleModel>>> getSchedules({
    required String date,
  });

  Future<Either<Failure, DailyPoojaScheduleModel>> completePooja(int id);

  Future<Either<Failure, List<DailyPoojaScheduleModel>>> batchComplete(
    List<int> ids,
  );
}

class DailyPoojaRemoteDataSourceImpl implements DailyPoojaRemoteDataSource {
  final ApiClient _apiClient;

  DailyPoojaRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<Either<Failure, List<DailyPoojaScheduleModel>>> getSchedules({
    required String date,
  }) async {
    return _apiClient.get(
      path: ApiConfig.dailyPoojas,
      queryParameters: {'date': date},
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final list = (data['data'] ?? data['schedules'] ?? []) as List;
        return list
            .map((e) =>
                DailyPoojaScheduleModel.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<Either<Failure, DailyPoojaScheduleModel>> completePooja(int id) async {
    return _apiClient.post(
      path: ApiConfig.completePooja(id),
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final scheduleData = data['data'] ?? data;
        return DailyPoojaScheduleModel.fromJson(
            scheduleData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, List<DailyPoojaScheduleModel>>> batchComplete(
    List<int> ids,
  ) async {
    return _apiClient.post(
      path: ApiConfig.batchComplete,
      data: {'ids': ids},
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final list = (data['data'] ?? data['schedules'] ?? []) as List;
        return list
            .map((e) =>
                DailyPoojaScheduleModel.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
  }
}
