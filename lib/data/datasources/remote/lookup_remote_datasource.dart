import 'package:dartz/dartz.dart';

import '../../../config/api_config.dart';
import '../../../core/api/api_client.dart';
import '../../../core/error/failures.dart';
import '../../models/lookup_models.dart';

abstract class LookupRemoteDataSource {
  Future<Either<Failure, List<DeityModel>>> getDeities();
  Future<Either<Failure, List<PoojaModel>>> getPoojas();
  Future<Either<Failure, List<NakshatraModel>>> getNakshatras();
  Future<Either<Failure, List<AccountModel>>> getAccounts();
}

class LookupRemoteDataSourceImpl implements LookupRemoteDataSource {
  final ApiClient _apiClient;

  LookupRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<Either<Failure, List<DeityModel>>> getDeities() async {
    return _apiClient.get(
      path: ApiConfig.deities,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final list = (data['data'] ?? data['deities'] ?? []) as List;
        return list
            .map((e) => DeityModel.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<Either<Failure, List<PoojaModel>>> getPoojas() async {
    return _apiClient.get(
      path: ApiConfig.poojas,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final list = (data['data'] ?? data['poojas'] ?? []) as List;
        return list
            .map((e) => PoojaModel.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<Either<Failure, List<NakshatraModel>>> getNakshatras() async {
    return _apiClient.get(
      path: ApiConfig.nakshathras,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final list = (data['data'] ?? data['nakshathras'] ?? []) as List;
        return list
            .map((e) => NakshatraModel.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
  }

  @override
  Future<Either<Failure, List<AccountModel>>> getAccounts() async {
    return _apiClient.get(
      path: ApiConfig.accountsAll,
      fromJson: (json) {
        final data = json as Map<String, dynamic>;
        final list = (data['data'] ?? data['accounts'] ?? []) as List;
        return list
            .map((e) => AccountModel.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
  }
}
