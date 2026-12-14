import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/deity_detail_model.dart';
import '../../models/paginated_response.dart';

abstract class DeityRemoteDataSource {
  Future<Either<Failure, PaginatedResponse<DeityDetailModel>>> getDeities({
    int page = 1,
    String? search,
    DeityType? deityType,
  });

  Future<Either<Failure, DeityDetailModel>> getDeity(int id);

  Future<Either<Failure, DeityDetailModel>> createDeity(DeityRequest request);

  Future<Either<Failure, DeityDetailModel>> updateDeity(
    int id,
    DeityRequest request,
  );

  Future<Either<Failure, void>> deleteDeity(int id);
}

class DeityRemoteDataSourceImpl implements DeityRemoteDataSource {
  final ApiClient _apiClient;

  DeityRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  static DeityDetailModel _parseOne(dynamic json) {
    final data = json as Map<String, dynamic>;
    return DeityDetailModel.fromJson(
      (data['data'] ?? data) as Map<String, dynamic>,
    );
  }

  @override
  Future<Either<Failure, PaginatedResponse<DeityDetailModel>>> getDeities({
    int page = 1,
    String? search,
    DeityType? deityType,
  }) {
    return _apiClient.get(
      path: ApiConfig.deityList,
      queryParameters: {
        'page': page,
        if (search != null && search.isNotEmpty) 'search': search,
        if (deityType != null) 'deity_type': deityType.value,
      },
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        DeityDetailModel.fromJson,
      ),
    );
  }

  @override
  Future<Either<Failure, DeityDetailModel>> getDeity(int id) {
    return _apiClient.get(path: ApiConfig.deity(id), fromJson: _parseOne);
  }

  @override
  Future<Either<Failure, DeityDetailModel>> createDeity(
    DeityRequest request,
  ) async {
    return _apiClient.postMultipart(
      path: ApiConfig.deityList,
      data: await request.toFormData(),
      fromJson: _parseOne,
    );
  }

  @override
  Future<Either<Failure, DeityDetailModel>> updateDeity(
    int id,
    DeityRequest request,
  ) async {
    return _apiClient.postMultipart(
      path: ApiConfig.deity(id),
      data: await request.toFormData(isUpdate: true),
      fromJson: _parseOne,
    );
  }

  @override
  Future<Either<Failure, void>> deleteDeity(int id) {
    return _apiClient.delete(path: ApiConfig.deity(id), fromJson: (_) {});
  }
}
