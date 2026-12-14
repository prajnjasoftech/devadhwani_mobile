import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../domain/repositories/deity_repository.dart';
import '../datasources/remote/deity_remote_datasource.dart';
import '../models/deity_detail_model.dart';
import '../models/paginated_response.dart';

class DeityRepositoryImpl implements DeityRepository {
  final DeityRemoteDataSource _remoteDataSource;

  DeityRepositoryImpl({required DeityRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Future<Either<Failure, PaginatedResponse<DeityDetailModel>>> getDeities({
    int page = 1,
    String? search,
    DeityType? deityType,
  }) {
    return _remoteDataSource.getDeities(
      page: page,
      search: search,
      deityType: deityType,
    );
  }

  @override
  Future<Either<Failure, DeityDetailModel>> getDeity(int id) =>
      _remoteDataSource.getDeity(id);

  @override
  Future<Either<Failure, DeityDetailModel>> createDeity(DeityRequest request) =>
      _remoteDataSource.createDeity(request);

  @override
  Future<Either<Failure, DeityDetailModel>> updateDeity(
    int id,
    DeityRequest request,
  ) =>
      _remoteDataSource.updateDeity(id, request);

  @override
  Future<Either<Failure, void>> deleteDeity(int id) =>
      _remoteDataSource.deleteDeity(id);
}
