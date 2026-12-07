import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/devotee_model.dart';
import '../../models/paginated_response.dart';

abstract class DevoteeRemoteDataSource {
  Future<Either<Failure, PaginatedResponse<DevoteeModel>>> getDevotees({
    int page = 1,
    int perPage = 20,
    String? search,
  });

  Future<Either<Failure, DevoteeModel>> getDevotee(int id);

  Future<Either<Failure, DevoteeModel>> createDevotee(CreateDevoteeRequest request);

  Future<Either<Failure, DevoteeModel>> updateDevotee(int id, CreateDevoteeRequest request);

  Future<Either<Failure, void>> deleteDevotee(int id);

  Future<Either<Failure, List<DevoteeModel>>> searchDevotees(String query);
}

class DevoteeRemoteDataSourceImpl implements DevoteeRemoteDataSource {
  final ApiClient _apiClient;

  DevoteeRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<Either<Failure, PaginatedResponse<DevoteeModel>>> getDevotees({
    int page = 1,
    int perPage = 20,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
      if (search != null && search.isNotEmpty) 'search': search,
    };

    return _apiClient.get(
      path: ApiConfig.devotees,
      queryParameters: queryParams,
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        (item) => DevoteeModel.fromJson(item),
      ),
    );
  }

  @override
  Future<Either<Failure, DevoteeModel>> getDevotee(int id) async {
    return _apiClient.get(
      path: ApiConfig.devotee(id),
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final devoteeData = data['data'] ?? data;
        return DevoteeModel.fromJson(devoteeData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, DevoteeModel>> createDevotee(CreateDevoteeRequest request) async {
    return _apiClient.post(
      path: ApiConfig.devotees,
      data: request.toJson(),
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final devoteeData = data['data'] ?? data;
        return DevoteeModel.fromJson(devoteeData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, DevoteeModel>> updateDevotee(int id, CreateDevoteeRequest request) async {
    return _apiClient.put(
      path: ApiConfig.devotee(id),
      data: request.toJson(),
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final devoteeData = data['data'] ?? data;
        return DevoteeModel.fromJson(devoteeData as Map<String, dynamic>);
      },
    );
  }

  @override
  Future<Either<Failure, void>> deleteDevotee(int id) async {
    return _apiClient.delete(
      path: ApiConfig.devotee(id),
      fromJson: (_) {},
    );
  }

  @override
  Future<Either<Failure, List<DevoteeModel>>> searchDevotees(String query) async {
    return _apiClient.get(
      path: ApiConfig.devotees,
      queryParameters: {
        'search': query,
        'per_page': 10,
      },
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? [];
        return items
            .map((item) => DevoteeModel.fromJson(item as Map<String, dynamic>))
            .toList();
      },
    );
  }
}
