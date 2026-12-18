import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/paginated_response.dart';
import '../../models/pooja_detail_model.dart';

abstract class PoojaRemoteDataSource {
  Future<Either<Failure, PaginatedResponse<PoojaDetailModel>>> getPoojas({
    int page = 1,
    String? search,
    int? deityId,
    PoojaFrequency? frequency,
  });

  Future<Either<Failure, PoojaDetailModel>> getPooja(int id);

  Future<Either<Failure, PoojaDetailModel>> createPooja(PoojaRequest request);

  Future<Either<Failure, PoojaDetailModel>> updatePooja(
    int id,
    PoojaRequest request,
  );

  Future<Either<Failure, void>> deletePooja(int id);
}

class PoojaRemoteDataSourceImpl implements PoojaRemoteDataSource {
  final ApiClient _apiClient;

  PoojaRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  static PoojaDetailModel _parseOne(dynamic json) {
    final data = json as Map<String, dynamic>;
    return PoojaDetailModel.fromJson(
      (data['data'] ?? data) as Map<String, dynamic>,
    );
  }

  @override
  Future<Either<Failure, PaginatedResponse<PoojaDetailModel>>> getPoojas({
    int page = 1,
    String? search,
    int? deityId,
    PoojaFrequency? frequency,
  }) {
    return _apiClient.get(
      path: ApiConfig.poojaList,
      // The API filters on any deity_id / frequency key that is present,
      // so leave them out entirely for "all".
      queryParameters: {
        'page': page,
        if (search != null && search.isNotEmpty) 'search': search,
        if (deityId != null) 'deity_id': deityId,
        if (frequency != null) 'frequency': frequency.value,
      },
      fromJson: (json) => PaginatedResponse.fromJson(
        json as Map<String, dynamic>,
        PoojaDetailModel.fromJson,
      ),
    );
  }

  @override
  Future<Either<Failure, PoojaDetailModel>> getPooja(int id) {
    return _apiClient.get(path: ApiConfig.pooja(id), fromJson: _parseOne);
  }

  @override
  Future<Either<Failure, PoojaDetailModel>> createPooja(PoojaRequest request) {
    return _apiClient.post(
      path: ApiConfig.poojaList,
      data: request.toJson(),
      fromJson: _parseOne,
    );
  }

  @override
  Future<Either<Failure, PoojaDetailModel>> updatePooja(
    int id,
    PoojaRequest request,
  ) {
    return _apiClient.put(
      path: ApiConfig.pooja(id),
      data: request.toJson(),
      fromJson: _parseOne,
    );
  }

  @override
  Future<Either<Failure, void>> deletePooja(int id) {
    return _apiClient.delete(path: ApiConfig.pooja(id), fromJson: (_) {});
  }
}
